import UIKit

protocol CandidatePanelViewDelegate: AnyObject {
    func candidatePanelDidRequestClose(_ view: CandidatePanelView)
    func candidatePanel(_ view: CandidatePanelView, didSelectCandidateAt index: Int)
    func candidatePanel(_ view: CandidatePanelView, didSelectSyllable syllable: String)
}

final class CandidatePanelView: UIView {
    weak var delegate: CandidatePanelViewDelegate?

    private let displayLabel = UILabel()
    private let collapseButton = UIButton(type: .system)
    private let pinyinScrollView = UIScrollView()
    private let pinyinStack = UIStackView()
    private let gridScrollView = UIScrollView()
    private let gridStack = UIStackView()
    private let pagerRow = UIStackView()
    private let previousPageButton = UIButton(type: .system)
    private let nextPageButton = UIButton(type: .system)
    private let pageLabel = UILabel()

    private let pageSize = 16
    private let gridColumns = 4
    private var candidates: [String] = []
    private var syllables: [String] = []
    private var activeSyllable: String?
    private var skin: KeyboardSkin = .mono
    private var page = 0
    private var pageCount = 1

    init() {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        isHidden = true
        configureView()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func present(
        display: String,
        candidates: [String],
        syllables: [String],
        activeSyllable: String?,
        skin: KeyboardSkin,
        resetPage: Bool
    ) {
        self.candidates = candidates
        self.syllables = syllables
        self.activeSyllable = activeSyllable
        self.skin = skin
        self.page = resetPage ? 0 : page

        backgroundColor = skin.background
        displayLabel.text = display
        displayLabel.textColor = skin.text
        collapseButton.tintColor = skin.text
        pageLabel.textColor = skin.secondaryText
        previousPageButton.tintColor = skin.accent
        nextPageButton.tintColor = skin.accent
        pinyinScrollView.isHidden = syllables.isEmpty

        rebuildPinyinOptions()
        rebuildGrid()
        updatePager()
    }

    private func configureView() {
        backgroundColor = .systemBackground

        let stack = UIStackView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.alignment = .fill
        stack.spacing = 6
        addSubview(stack)

        let topRow = UIStackView()
        topRow.translatesAutoresizingMaskIntoConstraints = false
        topRow.axis = .horizontal
        topRow.alignment = .center
        topRow.spacing = 6

        displayLabel.translatesAutoresizingMaskIntoConstraints = false
        displayLabel.font = .systemFont(ofSize: 16, weight: .semibold)
        displayLabel.textColor = .label
        displayLabel.lineBreakMode = .byTruncatingTail
        displayLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        topRow.addArrangedSubview(displayLabel)

        collapseButton.translatesAutoresizingMaskIntoConstraints = false
        collapseButton.setImage(UIImage(systemName: "chevron.up"), for: .normal)
        collapseButton.tintColor = .label
        collapseButton.accessibilityLabel = "收起候选面板"
        collapseButton.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            self.delegate?.candidatePanelDidRequestClose(self)
        }, for: .touchUpInside)
        topRow.addArrangedSubview(collapseButton)
        stack.addArrangedSubview(topRow)

        pinyinScrollView.translatesAutoresizingMaskIntoConstraints = false
        pinyinScrollView.showsHorizontalScrollIndicator = false
        pinyinScrollView.alwaysBounceHorizontal = true
        pinyinStack.translatesAutoresizingMaskIntoConstraints = false
        pinyinStack.axis = .horizontal
        pinyinStack.alignment = .center
        pinyinStack.spacing = 6
        pinyinScrollView.addSubview(pinyinStack)
        stack.addArrangedSubview(pinyinScrollView)

        gridScrollView.translatesAutoresizingMaskIntoConstraints = false
        gridScrollView.alwaysBounceVertical = false
        gridScrollView.showsVerticalScrollIndicator = false
        gridStack.translatesAutoresizingMaskIntoConstraints = false
        gridStack.axis = .vertical
        gridStack.alignment = .fill
        gridStack.spacing = 4
        gridScrollView.addSubview(gridStack)
        stack.addArrangedSubview(gridScrollView)
        gridScrollView.setContentHuggingPriority(.defaultLow, for: .vertical)
        gridScrollView.setContentCompressionResistancePriority(.defaultLow, for: .vertical)

        pagerRow.translatesAutoresizingMaskIntoConstraints = false
        pagerRow.axis = .horizontal
        pagerRow.alignment = .center
        pagerRow.spacing = 6
        previousPageButton.translatesAutoresizingMaskIntoConstraints = false
        previousPageButton.setImage(UIImage(systemName: "chevron.left"), for: .normal)
        previousPageButton.accessibilityLabel = "上一页候选"
        previousPageButton.addAction(UIAction { [weak self] _ in
            self?.changePage(-1)
        }, for: .touchUpInside)
        nextPageButton.translatesAutoresizingMaskIntoConstraints = false
        nextPageButton.setImage(UIImage(systemName: "chevron.right"), for: .normal)
        nextPageButton.accessibilityLabel = "下一页候选"
        nextPageButton.addAction(UIAction { [weak self] _ in
            self?.changePage(1)
        }, for: .touchUpInside)
        pageLabel.translatesAutoresizingMaskIntoConstraints = false
        pageLabel.font = .systemFont(ofSize: 12, weight: .medium)
        pageLabel.textAlignment = .center
        pageLabel.setContentHuggingPriority(.defaultLow, for: .horizontal)
        pagerRow.addArrangedSubview(previousPageButton)
        pagerRow.addArrangedSubview(pageLabel)
        pagerRow.addArrangedSubview(nextPageButton)
        stack.addArrangedSubview(pagerRow)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 6),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -4),

            topRow.heightAnchor.constraint(equalToConstant: 28),
            collapseButton.widthAnchor.constraint(equalToConstant: 28),
            collapseButton.heightAnchor.constraint(equalToConstant: 28),
            pinyinScrollView.heightAnchor.constraint(equalToConstant: 30),
            pagerRow.heightAnchor.constraint(equalToConstant: 26),
            previousPageButton.widthAnchor.constraint(equalToConstant: 26),
            previousPageButton.heightAnchor.constraint(equalToConstant: 26),
            nextPageButton.widthAnchor.constraint(equalToConstant: 26),
            nextPageButton.heightAnchor.constraint(equalToConstant: 26),

            pinyinStack.topAnchor.constraint(equalTo: pinyinScrollView.contentLayoutGuide.topAnchor),
            pinyinStack.bottomAnchor.constraint(equalTo: pinyinScrollView.contentLayoutGuide.bottomAnchor),
            pinyinStack.leadingAnchor.constraint(equalTo: pinyinScrollView.contentLayoutGuide.leadingAnchor),
            pinyinStack.trailingAnchor.constraint(equalTo: pinyinScrollView.contentLayoutGuide.trailingAnchor),
            pinyinStack.heightAnchor.constraint(equalTo: pinyinScrollView.frameLayoutGuide.heightAnchor),

            gridStack.topAnchor.constraint(equalTo: gridScrollView.contentLayoutGuide.topAnchor),
            gridStack.bottomAnchor.constraint(equalTo: gridScrollView.contentLayoutGuide.bottomAnchor),
            gridStack.leadingAnchor.constraint(equalTo: gridScrollView.contentLayoutGuide.leadingAnchor),
            gridStack.trailingAnchor.constraint(equalTo: gridScrollView.contentLayoutGuide.trailingAnchor),
            gridStack.widthAnchor.constraint(equalTo: gridScrollView.frameLayoutGuide.widthAnchor)
        ])
    }

    private func rebuildPinyinOptions() {
        pinyinStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        guard !syllables.isEmpty else { return }

        let label = UILabel()
        label.text = "拼音"
        label.font = .systemFont(ofSize: 12, weight: .medium)
        label.textColor = skin.secondaryText
        pinyinStack.addArrangedSubview(label)

        for syllable in syllables {
            let button = UIButton(type: .system)
            button.translatesAutoresizingMaskIntoConstraints = false
            button.setTitle(syllable, for: .normal)
            button.titleLabel?.font = .systemFont(ofSize: 13, weight: .medium)
            button.layer.cornerRadius = 8
            button.contentEdgeInsets = UIEdgeInsets(top: 4, left: 9, bottom: 4, right: 9)
            let selected = syllable == activeSyllable
            button.backgroundColor = selected ? skin.accent : skin.controlBackground
            button.setTitleColor(selected ? skin.accentText : skin.text, for: .normal)
            button.accessibilityLabel = "拼音 \(syllable)"
            button.addAction(UIAction { [weak self] _ in
                guard let self = self else { return }
                self.delegate?.candidatePanel(self, didSelectSyllable: syllable)
            }, for: .touchUpInside)
            pinyinStack.addArrangedSubview(button)
        }
    }

    private func rebuildGrid() {
        gridStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        pageCount = max(1, Int(ceil(Double(candidates.count) / Double(pageSize))))
        page = min(max(0, page), pageCount - 1)
        let start = page * pageSize

        let rowCount = max(1, Int(ceil(Double(min(pageSize, candidates.count)) / Double(gridColumns))))
        for rowIndex in 0..<max(4, rowCount) {
            let row = UIStackView()
            row.axis = .horizontal
            row.alignment = .fill
            row.distribution = .fillEqually
            row.spacing = 5
            row.translatesAutoresizingMaskIntoConstraints = false
            row.heightAnchor.constraint(equalToConstant: 34).isActive = true

            for column in 0..<gridColumns {
                let offset = rowIndex * gridColumns + column
                let absoluteIndex = start + offset
                if offset < pageSize, absoluteIndex < candidates.count {
                    let word = candidates[absoluteIndex]
                    let button = UIButton(type: .system)
                    button.translatesAutoresizingMaskIntoConstraints = false
                    button.setTitle(word, for: .normal)
                    button.titleLabel?.font = .systemFont(ofSize: 17, weight: .medium)
                    button.titleLabel?.adjustsFontSizeToFitWidth = true
                    button.titleLabel?.minimumScaleFactor = 0.7
                    button.setTitleColor(skin.text, for: .normal)
                    button.backgroundColor = skin.keyBackground
                    button.layer.cornerRadius = 8
                    button.layer.cornerCurve = .continuous
                    button.accessibilityLabel = "候选 \(word)"
                    button.addAction(UIAction { [weak self] _ in
                        guard let self = self else { return }
                        let index = self.page * self.pageSize + offset
                        self.delegate?.candidatePanel(self, didSelectCandidateAt: index)
                    }, for: .touchUpInside)
                    row.addArrangedSubview(button)
                } else {
                    row.addArrangedSubview(UIView())
                }
            }
            gridStack.addArrangedSubview(row)
        }
    }

    private func updatePager() {
        pageLabel.text = "\(page + 1) / \(pageCount)"
        previousPageButton.isEnabled = page > 0
        nextPageButton.isEnabled = page < pageCount - 1
        previousPageButton.alpha = previousPageButton.isEnabled ? 1 : 0.35
        nextPageButton.alpha = nextPageButton.isEnabled ? 1 : 0.35
        pinyinScrollView.isHidden = syllables.isEmpty
        pagerRow.isHidden = pageCount <= 1
    }

    private func changePage(_ delta: Int) {
        let newPage = min(max(0, page + delta), pageCount - 1)
        guard newPage != page else { return }
        page = newPage
        rebuildGrid()
        updatePager()
    }
}
