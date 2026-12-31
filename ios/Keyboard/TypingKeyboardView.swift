import UIKit

enum TypingMode: Int, CaseIterable {
    case pinyin26 = 0
    case pinyin9 = 1
    case english = 2
    case symbols = 3
    case emoji = 4

    var title: String {
        switch self {
        case .pinyin26: return "26键"
        case .pinyin9: return "9键"
        case .english: return "英文"
        case .symbols: return "数字符号"
        case .emoji: return "表情"
        }
    }
}

protocol TypingKeyboardViewDelegate: AnyObject {
    func typingKeyboardView(_ view: TypingKeyboardView, didChangeMode mode: TypingMode)
    func typingKeyboardView(_ view: TypingKeyboardView, didInput text: String)
    func typingKeyboardViewDidBackspace(_ view: TypingKeyboardView)
    func typingKeyboardViewDidSpace(_ view: TypingKeyboardView)
    func typingKeyboardViewDidCommitFirst(_ view: TypingKeyboardView)
    func typingKeyboardViewDidSend(_ view: TypingKeyboardView)
    func typingKeyboardViewDidInsertNewline(_ view: TypingKeyboardView)
    func typingKeyboardView(_ view: TypingKeyboardView, didSelectCandidateAt index: Int)
    func typingKeyboardView(_ view: TypingKeyboardView, didRequestPageChange delta: Int)
    func typingKeyboardViewDidRequestCandidatePanel(_ view: TypingKeyboardView)
}

/// The typing side of the keyboard. It only draws keys and emits intent; the controller
/// decides whether a key goes to the Pinyin engine, directly into the document, or both.
final class TypingKeyboardView: UIView {
    weak var delegate: TypingKeyboardViewDelegate?

    private(set) var mode: TypingMode = .pinyin9

    var isShifted: Bool {
        shifted
    }

    private var skin: KeyboardSkin
    private let candidateBar = UIView()
    private let preeditLabel = UILabel()
    private let candidateStack = UIStackView()
    private let previousPageButton = UIButton(type: .system)
    private let nextPageButton = UIButton(type: .system)
    private let moreButton = UIButton(type: .system)
    private let rowsStack = UIStackView()
    private let nineKeyContainer = UIView()
    private let contentStack = UIStackView()
    private var candidateBarHeightConstraint: NSLayoutConstraint?

    private var shifted = false
    private var candidates: [String] = []
    private var candidatePreEdit = ""
    private var candidatePage = 0
    private var candidatePageCount = 1
    private var moreAvailable = false

    private static let emojis = [
        "😀", "😂", "🥰", "😍", "😘", "🥺", "😳", "😌",
        "😏", "😊", "🙃", "🤗", "😢", "😭", "😡", "🤭",
        "👍", "👏", "🙏", "💪", "❤️", "💕", "✨", "🎉"
    ]

    init(skin: KeyboardSkin) {
        self.skin = skin
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        configureView()
        rebuildKeyboard()
        refreshCandidateBar()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setMode(_ mode: TypingMode) {
        self.mode = mode
        shifted = false
        clearCandidates()
        rebuildKeyboard()
    }

    func updateCandidates(
        preedit: String,
        candidates: [String],
        page: Int,
        pageCount: Int,
        moreAvailable: Bool = false
    ) {
        candidatePreEdit = preedit
        self.candidates = Array(candidates.prefix(5))
        candidatePage = page
        candidatePageCount = max(1, pageCount)
        self.moreAvailable = moreAvailable
        refreshCandidateBar()
    }

    func clearCandidates() {
        candidatePreEdit = ""
        candidates = []
        candidatePage = 0
        candidatePageCount = 1
        moreAvailable = false
        refreshCandidateBar()
    }

    private func switchMode(to newMode: TypingMode) {
        guard newMode != mode else {
            return
        }
        mode = newMode
        shifted = false
        clearCandidates()
        rebuildKeyboard()
        delegate?.typingKeyboardView(self, didChangeMode: newMode)
    }

    func chooseMode(_ newMode: TypingMode) {
        switchMode(to: newMode)
    }

    func applySkin(_ newSkin: KeyboardSkin) {
        skin = newSkin
        applySkinColors()
        rebuildKeyboard()
        refreshCandidateBar()
    }

    private func applySkinColors() {
        backgroundColor = skin.background
        preeditLabel.textColor = skin.secondaryText
        previousPageButton.tintColor = skin.accent
        nextPageButton.tintColor = skin.accent
        moreButton.tintColor = skin.accent
    }

    private func configureView() {
        backgroundColor = skin.background

        candidateBar.translatesAutoresizingMaskIntoConstraints = false
        candidateBar.backgroundColor = .clear

        preeditLabel.translatesAutoresizingMaskIntoConstraints = false
        preeditLabel.font = .systemFont(ofSize: 12.5, weight: .medium)
        preeditLabel.textColor = skin.secondaryText
        preeditLabel.lineBreakMode = .byTruncatingTail
        preeditLabel.numberOfLines = 1
        preeditLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        candidateStack.translatesAutoresizingMaskIntoConstraints = false
        candidateStack.axis = .horizontal
        candidateStack.alignment = .center
        candidateStack.spacing = 2
        candidateStack.distribution = .fillEqually

        previousPageButton.translatesAutoresizingMaskIntoConstraints = false
        previousPageButton.setImage(UIImage(systemName: "chevron.left"), for: .normal)
        previousPageButton.tintColor = skin.accent
        previousPageButton.accessibilityLabel = "上一页候选"
        previousPageButton.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            self.delegate?.typingKeyboardView(self, didRequestPageChange: -1)
        }, for: .touchUpInside)

        nextPageButton.translatesAutoresizingMaskIntoConstraints = false
        nextPageButton.setImage(UIImage(systemName: "chevron.right"), for: .normal)
        nextPageButton.tintColor = skin.accent
        nextPageButton.accessibilityLabel = "下一页候选"
        nextPageButton.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            self.delegate?.typingKeyboardView(self, didRequestPageChange: 1)
        }, for: .touchUpInside)

        moreButton.translatesAutoresizingMaskIntoConstraints = false
        moreButton.setImage(UIImage(systemName: "chevron.down"), for: .normal)
        moreButton.tintColor = skin.accent
        moreButton.accessibilityLabel = "展开更多候选"
        moreButton.isHidden = true
        moreButton.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            self.delegate?.typingKeyboardViewDidRequestCandidatePanel(self)
        }, for: .touchUpInside)

        let barStack = UIStackView(arrangedSubviews: [
            preeditLabel, previousPageButton, candidateStack, nextPageButton, moreButton
        ])
        barStack.translatesAutoresizingMaskIntoConstraints = false
        barStack.axis = .horizontal
        barStack.alignment = .center
        barStack.spacing = 4
        candidateBar.addSubview(barStack)

        rowsStack.translatesAutoresizingMaskIntoConstraints = false
        rowsStack.axis = .vertical
        rowsStack.alignment = .fill
        rowsStack.spacing = 5
        rowsStack.distribution = .fillEqually
        rowsStack.setContentHuggingPriority(.defaultLow, for: .vertical)

        configureNineKeyView()

        contentStack.translatesAutoresizingMaskIntoConstraints = false
        contentStack.axis = .vertical
        contentStack.alignment = .fill
        contentStack.spacing = 6
        contentStack.addArrangedSubview(candidateBar)
        contentStack.addArrangedSubview(rowsStack)
        contentStack.addArrangedSubview(nineKeyContainer)
        nineKeyContainer.isHidden = true
        addSubview(contentStack)

        let candidateBarHeightConstraint = candidateBar.heightAnchor.constraint(equalToConstant: 38)
        self.candidateBarHeightConstraint = candidateBarHeightConstraint
        candidateBar.isHidden = false

        let preeditWidthConstraint = preeditLabel.widthAnchor.constraint(equalToConstant: 58)
        preeditWidthConstraint.priority = UILayoutPriority(999)

        NSLayoutConstraint.activate([
            contentStack.topAnchor.constraint(equalTo: topAnchor),
            contentStack.leadingAnchor.constraint(equalTo: leadingAnchor),
            contentStack.trailingAnchor.constraint(equalTo: trailingAnchor),
            contentStack.bottomAnchor.constraint(equalTo: bottomAnchor),

            candidateBarHeightConstraint,

            preeditWidthConstraint,
            previousPageButton.widthAnchor.constraint(equalToConstant: 16),
            previousPageButton.heightAnchor.constraint(equalToConstant: 28),
            nextPageButton.widthAnchor.constraint(equalToConstant: 16),
            nextPageButton.heightAnchor.constraint(equalToConstant: 28),
            moreButton.widthAnchor.constraint(equalToConstant: 18),
            moreButton.heightAnchor.constraint(equalToConstant: 28),

            barStack.topAnchor.constraint(equalTo: candidateBar.topAnchor),
            barStack.leadingAnchor.constraint(equalTo: candidateBar.leadingAnchor),
            barStack.trailingAnchor.constraint(equalTo: candidateBar.trailingAnchor),
            barStack.bottomAnchor.constraint(equalTo: candidateBar.bottomAnchor)
        ])
    }

    private func configureNineKeyView() {
        nineKeyContainer.translatesAutoresizingMaskIntoConstraints = false
        nineKeyContainer.isHidden = true
        nineKeyContainer.setContentHuggingPriority(.defaultLow, for: .vertical)

        let leftColumn = UIStackView(arrangedSubviews: [
            punctuationKey("，"),
            punctuationKey("。"),
            punctuationKey("?"),
            punctuationKey("!")
        ])
        leftColumn.axis = .vertical
        leftColumn.alignment = .fill
        leftColumn.spacing = 4
        leftColumn.distribution = .fillEqually
        leftColumn.translatesAutoresizingMaskIntoConstraints = false
        leftColumn.widthAnchor.constraint(equalToConstant: 36).isActive = true

        let digitRows = [
            makeKeyboardRow([
                makeModeKey(title: "@/.", mode: .symbols, fontSize: 15, badge: "1"),
                makeKey(title: "ABC", style: .letter, fontSize: 18, input: "2", badge: "2"),
                makeKey(title: "DEF", style: .letter, fontSize: 18, input: "3", badge: "3")
            ]),
            makeKeyboardRow([
                makeKey(title: "GHI", style: .letter, fontSize: 18, input: "4", badge: "4"),
                makeKey(title: "JKL", style: .letter, fontSize: 18, input: "5", badge: "5"),
                makeKey(title: "MNO", style: .letter, fontSize: 18, input: "6", badge: "6")
            ]),
            makeKeyboardRow([
                makeKey(title: "PQRS", style: .letter, fontSize: 18, input: "7", badge: "7"),
                makeKey(title: "TUV", style: .letter, fontSize: 18, input: "8", badge: "8"),
                makeKey(title: "WXYZ", style: .letter, fontSize: 18, input: "9", badge: "9")
            ])
        ]
        let grid = UIStackView(arrangedSubviews: digitRows)
        grid.axis = .vertical
        grid.alignment = .fill
        grid.spacing = 5
        grid.distribution = .fillEqually

        let rightColumn = UIStackView(arrangedSubviews: [
            backspaceKey(),
            newlineKey(),
            inputKey("0")
        ])
        rightColumn.axis = .vertical
        rightColumn.alignment = .fill
        rightColumn.spacing = 5
        rightColumn.distribution = .fillEqually
        rightColumn.translatesAutoresizingMaskIntoConstraints = false
        rightColumn.widthAnchor.constraint(equalToConstant: 46).isActive = true

        let topArea = UIStackView(arrangedSubviews: [leftColumn, grid, rightColumn])
        topArea.translatesAutoresizingMaskIntoConstraints = false
        topArea.axis = .horizontal
        topArea.alignment = .fill
        topArea.spacing = 5
        topArea.distribution = .fill

        let bottomRow = makeKeyboardRow([
            makeModeKey(title: "符号", mode: .symbols, fontSize: 13),
            makeModeKey(title: "123", mode: .symbols, fontSize: 13),
            spaceKey(),
            makeModeKey(title: "中/英", mode: .english, fontSize: 12),
            sendKey()
        ])
        bottomRow.translatesAutoresizingMaskIntoConstraints = false

        nineKeyContainer.addSubview(topArea)
        nineKeyContainer.addSubview(bottomRow)

        NSLayoutConstraint.activate([
            topArea.topAnchor.constraint(equalTo: nineKeyContainer.topAnchor),
            topArea.leadingAnchor.constraint(equalTo: nineKeyContainer.leadingAnchor),
            topArea.trailingAnchor.constraint(equalTo: nineKeyContainer.trailingAnchor),

            bottomRow.topAnchor.constraint(equalTo: topArea.bottomAnchor, constant: 5),
            bottomRow.leadingAnchor.constraint(equalTo: nineKeyContainer.leadingAnchor),
            bottomRow.trailingAnchor.constraint(equalTo: nineKeyContainer.trailingAnchor),
            bottomRow.bottomAnchor.constraint(equalTo: nineKeyContainer.bottomAnchor),
            bottomRow.heightAnchor.constraint(equalTo: nineKeyContainer.heightAnchor, multiplier: 0.24)
        ])
    }

    private func makeModeKey(
        title: String,
        mode: TypingMode,
        fontSize: CGFloat,
        badge: String? = nil
    ) -> UIButton {
        let button = makeKey(title: title, style: .control, fontSize: fontSize, badge: badge)
        button.addAction(UIAction { [weak self] _ in
            self?.switchMode(to: mode)
        }, for: .touchUpInside)
        return button
    }

    private func rebuildKeyboard() {
        rowsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }

        if mode == .pinyin9 {
            rowsStack.isHidden = true
            nineKeyContainer.isHidden = false
            refreshCandidateBar()
            return
        }
        nineKeyContainer.isHidden = true
        rowsStack.isHidden = false

        switch mode {
        case .pinyin26:
            rebuild26(shiftTitle: "分词", shiftAction: { [weak self] in
                guard let self = self else { return }
                self.delegate?.typingKeyboardViewDidCommitFirst(self)
            })
        case .english:
            rebuild26(shiftTitle: shifted ? "⬆︎" : "⇧", shiftAction: { [weak self] in
                guard let self = self else { return }
                self.shifted.toggle()
                self.rebuildKeyboard()
            })
        case .symbols:
            rebuildSymbols()
        case .emoji:
            rebuildEmoji()
        case .pinyin9:
            break
        }

        refreshCandidateBar()
    }

    private func rebuild26(shiftTitle: String, shiftAction: @escaping () -> Void) {
        let row1 = makeKeyboardRow(letters(in: "qwertyuiop"))
        let row2 = makeKeyboardRow(letters(in: "asdfghjkl"), margins: 14)
        let shift = makeKey(title: shiftTitle, style: .control, fontSize: 13)
        shift.addAction(UIAction { _ in shiftAction() }, for: .touchUpInside)
        let row3 = makeKeyboardRow([shift] + letters(in: "zxcvbnm") + [backspaceKey()])
        let punctuation = mode == .english ? [",", "."] : ["，", "。"]
        let row4 = makeKeyboardRow([
            punctuationKey(punctuation[0]),
            spaceKey(),
            punctuationKey(punctuation[1]),
            sendKey()
        ])
        [row1, row2, row3, row4].forEach { rowsStack.addArrangedSubview($0) }
    }

    private func rebuildSymbols() {
        let row1 = makeKeyboardRow(["1", "2", "3", "4", "5"].map { inputKey($0) })
        let row2 = makeKeyboardRow(["6", "7", "8", "9", "0"].map { inputKey($0) })
        let row3 = makeKeyboardRow(["，", "。", "？", "！", "："].map { inputKey($0) })
        let row4 = makeKeyboardRow([
            inputKey("@"),
            inputKey("#"),
            backspaceKey(),
            spaceKey(),
            sendKey()
        ])
        [row1, row2, row3, row4].forEach { rowsStack.addArrangedSubview($0) }
    }

    private func rebuildEmoji() {
        for offset in stride(from: 0, to: Self.emojis.count, by: 8) {
            let slice = Array(Self.emojis[offset..<min(offset + 8, Self.emojis.count)])
            let row = makeKeyboardRow(slice.map { emojiKey($0) })
            rowsStack.addArrangedSubview(row)
        }
        let bottom = makeKeyboardRow([backspaceKey(), spaceKey(), sendKey()])
        rowsStack.addArrangedSubview(bottom)
    }

    private func letters(in letters: String) -> [UIButton] {
        letters.map { letter in
            let base = String(letter)
            let display = (mode == .english && shifted) ? base.uppercased() : base
            let button = makeKey(title: display, style: .letter, fontSize: 20)
            button.accessibilityLabel = display
            button.addAction(UIAction { [weak self] _ in
                guard let self = self else { return }
                let output = (self.mode == .english && self.shifted) ? base.uppercased() : base
                self.delegate?.typingKeyboardView(self, didInput: output)
                if self.mode == .english && self.shifted {
                    self.shifted = false
                    self.rebuildKeyboard()
                }
            }, for: .touchUpInside)
            return button
        }
    }

    private func inputKey(_ value: String) -> UIButton {
        let button = makeKey(title: value, style: .letter, fontSize: 19)
        button.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            self.delegate?.typingKeyboardView(self, didInput: value)
        }, for: .touchUpInside)
        return button
    }

    private func punctuationKey(_ value: String) -> UIButton {
        let button = makeKey(title: value, style: .control, fontSize: 17)
        button.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            self.delegate?.typingKeyboardView(self, didInput: value)
        }, for: .touchUpInside)
        return button
    }

    private func emojiKey(_ value: String) -> UIButton {
        let button = makeKey(title: value, style: .letter, fontSize: 21)
        button.accessibilityLabel = value
        button.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            self.delegate?.typingKeyboardView(self, didInput: value)
        }, for: .touchUpInside)
        return button
    }

    private func backspaceKey() -> UIButton {
        let button = makeKey(title: "⌫", style: .control, fontSize: 20)
        button.accessibilityLabel = "退格"
        button.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            self.delegate?.typingKeyboardViewDidBackspace(self)
        }, for: .touchUpInside)
        return button
    }

    private func spaceKey() -> UIButton {
        let button = makeKey(title: "空格", style: .control, fontSize: 14)
        button.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            self.delegate?.typingKeyboardViewDidSpace(self)
        }, for: .touchUpInside)
        return button
    }

    private func sendKey() -> UIButton {
        let button = makeKey(title: "发送", style: .send, fontSize: 15)
        button.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            self.delegate?.typingKeyboardViewDidSend(self)
        }, for: .touchUpInside)
        return button
    }

    private func newlineKey() -> UIButton {
        let button = makeKey(title: "换行", style: .control, fontSize: 13)
        button.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            self.delegate?.typingKeyboardViewDidInsertNewline(self)
        }, for: .touchUpInside)
        return button
    }

    private enum KeyStyle: Equatable {
        case letter
        case control
        case send
    }

    private func makeKey(
        title: String,
        style: KeyStyle,
        fontSize: CGFloat,
        input: String? = nil,
        badge: String? = nil
    ) -> UIButton {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: fontSize, weight: style == .send ? .semibold : .regular)
        button.titleLabel?.lineBreakMode = .byTruncatingTail
        button.titleLabel?.adjustsFontSizeToFitWidth = true
        button.titleLabel?.minimumScaleFactor = 0.65
        button.setTitleColor(style == .send ? skin.accentText : skin.text, for: .normal)
        switch style {
        case .letter:
            button.backgroundColor = skin.keyBackground
        case .control:
            button.backgroundColor = skin.controlBackground
        case .send:
            button.backgroundColor = skin.accent
        }
        button.layer.cornerRadius = 7
        button.layer.cornerCurve = .continuous
        button.contentEdgeInsets = UIEdgeInsets(top: 2, left: 2, bottom: 2, right: 2)
        if let badge = badge {
            let badgeLabel = UILabel()
            badgeLabel.translatesAutoresizingMaskIntoConstraints = false
            badgeLabel.text = badge
            badgeLabel.font = .systemFont(ofSize: 10.5, weight: .medium)
            badgeLabel.textColor = skin.secondaryText
            badgeLabel.isUserInteractionEnabled = false
            button.addSubview(badgeLabel)
            NSLayoutConstraint.activate([
                badgeLabel.topAnchor.constraint(equalTo: button.topAnchor, constant: 4),
                badgeLabel.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: -6)
            ])
        }
        if input != nil {
            button.addAction(UIAction { [weak self] _ in
                guard let self = self, let input = input else { return }
                self.delegate?.typingKeyboardView(self, didInput: input)
            }, for: .touchUpInside)
        }
        return button
    }

    private func makeKeyboardRow(_ keys: [UIButton], margins: CGFloat = 0) -> UIStackView {
        let row = UIStackView(arrangedSubviews: keys)
        row.axis = .horizontal
        row.alignment = .fill
        row.spacing = 5
        row.distribution = .fillEqually
        if margins > 0 {
            row.isLayoutMarginsRelativeArrangement = true
            row.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 0, leading: margins, bottom: 0, trailing: margins)
        }
        return row
    }

    private func refreshCandidateBar() {
        if mode == .pinyin26 || mode == .pinyin9 {
            candidateStack.isHidden = candidates.isEmpty
            previousPageButton.isHidden = candidates.isEmpty || candidatePageCount <= 1
            nextPageButton.isHidden = candidates.isEmpty || candidatePageCount <= 1
            previousPageButton.isEnabled = candidatePage > 0
            nextPageButton.isEnabled = candidatePage < candidatePageCount - 1
            preeditLabel.text = candidatePreEdit
        } else {
            candidates = []
            candidatePreEdit = ""
            candidateStack.isHidden = true
            previousPageButton.isHidden = true
            nextPageButton.isHidden = true
            preeditLabel.text = ""
        }

        candidateStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        moreButton.isHidden = !moreAvailable
        guard !candidates.isEmpty else {
            return
        }
        for (index, candidate) in candidates.enumerated() {
            let button = UIButton(type: .system)
            button.translatesAutoresizingMaskIntoConstraints = false
            button.setTitle(candidate, for: .normal)
            button.titleLabel?.font = .systemFont(ofSize: 16, weight: .medium)
            button.titleLabel?.lineBreakMode = .byTruncatingTail
            button.titleLabel?.adjustsFontSizeToFitWidth = true
            button.titleLabel?.minimumScaleFactor = 0.7
            button.setTitleColor(index == 0 ? skin.accent : skin.text, for: .normal)
            button.accessibilityLabel = "候选 \(candidate)"
            button.addAction(UIAction { [weak self] _ in
                guard let self = self else { return }
                self.delegate?.typingKeyboardView(self, didSelectCandidateAt: index)
            }, for: .touchUpInside)
            candidateStack.addArrangedSubview(button)
        }
    }
}
