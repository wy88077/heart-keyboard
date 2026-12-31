import UIKit

enum ReplyBoardContext {
    case reply
    case polish
}

struct ReplyBoardStyle {
    let key: String
    let title: String
    let emoji: String
    let prompt: String

    static let all: [ReplyBoardStyle] = [
        ReplyBoardStyle(key: "gaoqing", title: "高情商", emoji: "🌈", prompt: "高情商：先听懂她在说什么，再像熟人一样接一句；关心要具体，不堆安慰，不做心理咨询，不写万能高情商话术。"),
        ReplyBoardStyle(key: "ziran", title: "自然表达", emoji: "🔗", prompt: "自然表达：像平时微信随手发，短、口语、有具体反应；不端着、不铺垫，不写标准答案。"),
        ReplyBoardStyle(key: "youmo", title: "幽默", emoji: "😂", prompt: "幽默：有具体笑点，抓她的话头抖机灵；像朋友聊天，不背冷笑话，不硬凑网络梗。"),
        ReplyBoardStyle(key: "tianyan", title: "甜言蜜语", emoji: "🍭", prompt: "甜言蜜语：甜在细节和偏心，像真的在谈恋爱；少用“你是我的全世界”这种模板，不油腻。"),
        ReplyBoardStyle(key: "dui", title: "怼一下", emoji: "💥", prompt: "怼一下：像熟人斗嘴，抓她话头反将一军；有来回但不真伤人，不羞辱、不低俗。"),
        ReplyBoardStyle(key: "zhonger", title: "中二少年", emoji: "💪", prompt: "中二少年：像真人突然犯中二，热血夸张但别念一大段设定；带一点自己也知道在犯傻的可爱。"),
        ReplyBoardStyle(key: "wenyan", title: "文言古风", emoji: "📜", prompt: "文言古风：短促、有古意，像古装人物随口一说；别堆典故、骈文和生僻词，要让人一眼看懂。"),
        ReplyBoardStyle(key: "sheniu", title: "社牛", emoji: "🤠", prompt: "社牛：自来熟、热情、会接场，不冷场；像真的会聊天的朋友，不像主持人背串词。"),
        ReplyBoardStyle(key: "xiaoshuo", title: "小说男主", emoji: "🎬", prompt: "小说男主：克制、有画面和留白，像真人说话；避开“低沉沙哑、眸色一暗、呼吸一滞”这类霸总套话，不油腻。"),
        ReplyBoardStyle(key: "gaoleng", title: "高冷毒舌", emoji: "❄️", prompt: "高冷毒舌：话少、冷幽默、带点刺，但刺的是事不是人；别PUA、别羞辱，也别硬装高冷。"),
        ReplyBoardStyle(key: "zhexue", title: "哲学废话王", emoji: "🤔", prompt: "哲学废话王：一本正经地绕一句废话文学，像朋友胡说八道；别真写成论文、鸡汤或大道理。"),
        ReplyBoardStyle(key: "xiangsheng", title: "相声搭子", emoji: "🎤", prompt: "相声搭子：一逗一捧、有来有回；用口语节奏，不要每句都抖包袱，也不要硬煽情。"),
        ReplyBoardStyle(key: "tiangou", title: "舔狗", emoji: "🐶", prompt: "舔狗：夸她刚说的具体点，彩虹屁要具体；别用“你值得全世界”这类模板，热情但体面，不卑微。")
    ]
}

protocol ReplyBoardViewDelegate: AnyObject {
    func replyBoardViewDidRequestPaste(_ view: ReplyBoardView)
    func replyBoardViewDidRequestScreenshot(_ view: ReplyBoardView)
    func replyBoardView(_ view: ReplyBoardView, didSelectStyle style: ReplyBoardStyle)
    func replyBoardViewDidRequestRefresh(_ view: ReplyBoardView)
    func replyBoardView(_ view: ReplyBoardView, didSelectReplyAt index: Int)
    func replyBoardViewDidRequestBack(_ view: ReplyBoardView)
    func replyBoardViewDidRequestClear(_ view: ReplyBoardView)
    func replyBoardViewDidRequestSend(_ view: ReplyBoardView)
    func replyBoardViewDidRequestBackspace(_ view: ReplyBoardView)
}

final class ReplyBoardView: UIView {
    weak var delegate: ReplyBoardViewDelegate?

    private let brandColor: UIColor
    private let styles: [ReplyBoardStyle]
    private let stylesView = UIView()
    private let resultsView = UIView()
    private let pasteButton = UIButton(type: .system)
    private let screenshotButton = UIButton(type: .system)
    private let styleRowsStack = UIStackView()
    private let styleRail = UIStackView()
    private let backButton = UIButton(type: .system)
    private let resultTitleLabel = UILabel()
    private let sendButton = UIButton(type: .system)
    private let sourceCard = UIView()
    private let sourceLabel = UILabel()
    private let refreshButton = UIButton(type: .system)
    private let recommendationLabel = UILabel()
    private let diagnosticLabel = UILabel()
    private let resultsScrollView = UIScrollView()
    private let suggestionsStack = UIStackView()
    private let spinner = UIActivityIndicatorView(style: .medium)
    private let toastLabel = UILabel()

    private var context: ReplyBoardContext = .reply
    private var sourceText = ""
    private var selectedStyleKey: String?
    private var suggestionControls: [ReplySuggestionControl] = []
    private var toastWorkItem: DispatchWorkItem?
    private var isLoading = false

    init(brandColor: UIColor, styles: [ReplyBoardStyle]) {
        self.brandColor = brandColor
        self.styles = styles
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        configureView()
        updateContextLabels()
        rebuildStyleGrid()
        showStyles(keepSource: true)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setContext(_ context: ReplyBoardContext) {
        if self.context != context {
            self.context = context
            selectedStyleKey = nil
            sourceText = ""
            updateContextLabels()
            rebuildStyleGrid()
            showStyles(keepSource: true)
        }
    }

    func setSource(_ text: String) {
        sourceText = text
        updatePasteButton()
    }

    func setSelectedStyleKey(_ key: String?) {
        selectedStyleKey = key
        updateStyleSelection()
    }

    func showStyles(keepSource: Bool) {
        if !keepSource {
            sourceText = ""
        }
        isLoading = false
        spinner.stopAnimating()
        stylesView.isHidden = false
        resultsView.isHidden = true
        updatePasteButton()
        updateStyleSelection()
    }

    func showLoading(source: String, style: ReplyBoardStyle) {
        sourceText = source
        selectedStyleKey = style.key
        isLoading = true
        startResultsView(style: style)
        diagnosticLabel.text = nil
        diagnosticLabel.isHidden = true
        refreshButton.isEnabled = false
        spinner.startAnimating()
        clearSuggestions()
    }

    func showResults(
        source: String,
        style: ReplyBoardStyle,
        replies: [ReplyOption],
        diagnostic: String?
    ) {
        sourceText = source
        selectedStyleKey = style.key
        isLoading = false
        startResultsView(style: style)
        refreshButton.isEnabled = true
        spinner.stopAnimating()
        if let diagnostic = diagnostic, !diagnostic.isEmpty {
            diagnosticLabel.text = "AI 连不上：\(diagnostic)"
            diagnosticLabel.isHidden = false
        } else {
            diagnosticLabel.text = nil
            diagnosticLabel.isHidden = true
        }
        clearSuggestions()
        suggestionControls = replies.enumerated().map { index, reply in
            let control = ReplySuggestionControl(index: index, text: reply.text)
            control.addAction(UIAction { [weak self] _ in
                guard let self = self else { return }
                self.delegate?.replyBoardView(self, didSelectReplyAt: index)
            }, for: .touchUpInside)
            suggestionsStack.addArrangedSubview(control)
            return control
        }
        sourceLabel.text = source
    }

    func setSelectedReplyIndex(_ index: Int?) {
        for (itemIndex, control) in suggestionControls.enumerated() {
            control.isPicked = itemIndex == index
        }
    }

    func showToast(_ message: String) {
        toastWorkItem?.cancel()
        toastLabel.text = message
        toastLabel.isHidden = false
        let work = DispatchWorkItem { [weak self] in
            self?.toastLabel.isHidden = true
        }
        toastWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8, execute: work)
    }

    func selectedReplyCount() -> Int {
        suggestionControls.count
    }

    private func configureView() {
        backgroundColor = .clear

        stylesView.translatesAutoresizingMaskIntoConstraints = false
        resultsView.translatesAutoresizingMaskIntoConstraints = false
        resultsView.isHidden = true
        addSubview(stylesView)
        addSubview(resultsView)

        NSLayoutConstraint.activate([
            stylesView.topAnchor.constraint(equalTo: topAnchor),
            stylesView.leadingAnchor.constraint(equalTo: leadingAnchor),
            stylesView.trailingAnchor.constraint(equalTo: trailingAnchor),
            stylesView.bottomAnchor.constraint(equalTo: bottomAnchor),
            resultsView.topAnchor.constraint(equalTo: topAnchor),
            resultsView.leadingAnchor.constraint(equalTo: leadingAnchor),
            resultsView.trailingAnchor.constraint(equalTo: trailingAnchor),
            resultsView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        configureStylesView()
        configureResultsView()

        toastLabel.translatesAutoresizingMaskIntoConstraints = false
        toastLabel.font = .systemFont(ofSize: 12.5, weight: .medium)
        toastLabel.textColor = .systemBackground
        toastLabel.backgroundColor = .label.withAlphaComponent(0.86)
        toastLabel.layer.cornerRadius = 12
        toastLabel.layer.masksToBounds = true
        toastLabel.textAlignment = .center
        toastLabel.numberOfLines = 1
        toastLabel.isHidden = true
        addSubview(toastLabel)
        NSLayoutConstraint.activate([
            toastLabel.centerXAnchor.constraint(equalTo: centerXAnchor),
            toastLabel.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            toastLabel.heightAnchor.constraint(greaterThanOrEqualToConstant: 26),
            toastLabel.widthAnchor.constraint(lessThanOrEqualTo: widthAnchor, constant: -30)
        ])
    }

    private func configureStylesView() {
        pasteButton.translatesAutoresizingMaskIntoConstraints = false
        pasteButton.titleLabel?.font = .systemFont(ofSize: 13.5, weight: .medium)
        pasteButton.setTitleColor(.label, for: .normal)
        pasteButton.backgroundColor = .secondarySystemFill
        pasteButton.contentHorizontalAlignment = .center
        pasteButton.layer.cornerRadius = 10
        pasteButton.contentEdgeInsets = UIEdgeInsets(top: 0, left: 10, bottom: 0, right: 10)
        pasteButton.titleLabel?.lineBreakMode = .byTruncatingTail
        pasteButton.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            self.delegate?.replyBoardViewDidRequestPaste(self)
        }, for: .touchUpInside)

        screenshotButton.translatesAutoresizingMaskIntoConstraints = false
        screenshotButton.setTitle("截图回复", for: .normal)
        screenshotButton.setTitleColor(.systemBackground, for: .normal)
        screenshotButton.titleLabel?.font = .systemFont(ofSize: 12.5, weight: .semibold)
        screenshotButton.backgroundColor = brandColor
        screenshotButton.layer.cornerRadius = 10
        screenshotButton.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            self.delegate?.replyBoardViewDidRequestScreenshot(self)
        }, for: .touchUpInside)

        let pasteRow = UIStackView(arrangedSubviews: [pasteButton, screenshotButton])
        pasteRow.translatesAutoresizingMaskIntoConstraints = false
        pasteRow.axis = .horizontal
        pasteRow.alignment = .fill
        pasteRow.spacing = 6
        pasteRow.distribution = .fill
        stylesView.addSubview(pasteRow)

        styleRowsStack.translatesAutoresizingMaskIntoConstraints = false
        styleRowsStack.axis = .vertical
        styleRowsStack.alignment = .fill
        styleRowsStack.spacing = 4
        styleRowsStack.distribution = .fillEqually

        styleRail.translatesAutoresizingMaskIntoConstraints = false
        styleRail.axis = .vertical
        styleRail.alignment = .fill
        styleRail.spacing = 5
        styleRail.distribution = .fillEqually
        for item in railItems() {
            styleRail.addArrangedSubview(item)
        }

        let body = UIStackView(arrangedSubviews: [styleRowsStack, styleRail])
        body.translatesAutoresizingMaskIntoConstraints = false
        body.axis = .horizontal
        body.alignment = .fill
        body.spacing = 5
        body.distribution = .fill
        stylesView.addSubview(body)

        NSLayoutConstraint.activate([
            pasteRow.topAnchor.constraint(equalTo: stylesView.topAnchor),
            pasteRow.leadingAnchor.constraint(equalTo: stylesView.leadingAnchor),
            pasteRow.trailingAnchor.constraint(equalTo: stylesView.trailingAnchor),
            pasteRow.heightAnchor.constraint(equalToConstant: 40),
            screenshotButton.widthAnchor.constraint(equalToConstant: 84),

            body.topAnchor.constraint(equalTo: pasteRow.bottomAnchor, constant: 6),
            body.leadingAnchor.constraint(equalTo: stylesView.leadingAnchor),
            body.trailingAnchor.constraint(equalTo: stylesView.trailingAnchor),
            body.bottomAnchor.constraint(equalTo: stylesView.bottomAnchor),
            styleRail.widthAnchor.constraint(equalToConstant: 46)
        ])
    }

    private func configureResultsView() {
        backButton.translatesAutoresizingMaskIntoConstraints = false
        backButton.setImage(UIImage(systemName: "chevron.left"), for: .normal)
        backButton.tintColor = .label
        backButton.accessibilityLabel = "返回风格列表"
        backButton.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            self.delegate?.replyBoardViewDidRequestBack(self)
        }, for: .touchUpInside)

        resultTitleLabel.translatesAutoresizingMaskIntoConstraints = false
        resultTitleLabel.font = .systemFont(ofSize: 13.5, weight: .semibold)
        resultTitleLabel.textColor = .label
        resultTitleLabel.lineBreakMode = .byTruncatingTail

        sendButton.translatesAutoresizingMaskIntoConstraints = false
        sendButton.setTitle("发送", for: .normal)
        sendButton.setTitleColor(.systemBackground, for: .normal)
        sendButton.titleLabel?.font = .systemFont(ofSize: 12.5, weight: .semibold)
        sendButton.backgroundColor = brandColor
        sendButton.layer.cornerRadius = 9
        sendButton.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            self.delegate?.replyBoardViewDidRequestSend(self)
        }, for: .touchUpInside)

        let header = UIStackView(arrangedSubviews: [backButton, resultTitleLabel, UIView(), sendButton])
        header.translatesAutoresizingMaskIntoConstraints = false
        header.axis = .horizontal
        header.alignment = .center
        header.spacing = 6
        resultsView.addSubview(header)

        sourceCard.translatesAutoresizingMaskIntoConstraints = false
        sourceCard.backgroundColor = brandColor.withAlphaComponent(0.11)
        sourceCard.layer.cornerRadius = 10
        resultsView.addSubview(sourceCard)

        sourceLabel.translatesAutoresizingMaskIntoConstraints = false
        sourceLabel.font = .systemFont(ofSize: 12.5, weight: .medium)
        sourceLabel.textColor = .label
        sourceLabel.numberOfLines = 2
        sourceLabel.lineBreakMode = .byTruncatingTail
        sourceCard.addSubview(sourceLabel)

        refreshButton.translatesAutoresizingMaskIntoConstraints = false
        refreshButton.setTitle("换一换", for: .normal)
        refreshButton.setTitleColor(brandColor, for: .normal)
        refreshButton.titleLabel?.font = .systemFont(ofSize: 12, weight: .semibold)
        refreshButton.backgroundColor = .systemBackground
        refreshButton.layer.cornerRadius = 8
        refreshButton.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            self.delegate?.replyBoardViewDidRequestRefresh(self)
        }, for: .touchUpInside)
        sourceCard.addSubview(refreshButton)

        recommendationLabel.translatesAutoresizingMaskIntoConstraints = false
        recommendationLabel.font = .systemFont(ofSize: 12.5, weight: .semibold)
        recommendationLabel.textColor = .secondaryLabel
        resultsView.addSubview(recommendationLabel)

        diagnosticLabel.translatesAutoresizingMaskIntoConstraints = false
        diagnosticLabel.font = .systemFont(ofSize: 10.5, weight: .medium)
        diagnosticLabel.textColor = .secondaryLabel
        diagnosticLabel.numberOfLines = 2
        diagnosticLabel.isHidden = true
        resultsView.addSubview(diagnosticLabel)

        resultsScrollView.translatesAutoresizingMaskIntoConstraints = false
        resultsScrollView.showsVerticalScrollIndicator = true
        resultsScrollView.alwaysBounceVertical = true
        resultsView.addSubview(resultsScrollView)

        suggestionsStack.translatesAutoresizingMaskIntoConstraints = false
        suggestionsStack.axis = .vertical
        suggestionsStack.alignment = .fill
        suggestionsStack.spacing = 6
        resultsScrollView.addSubview(suggestionsStack)

        spinner.translatesAutoresizingMaskIntoConstraints = false
        spinner.color = brandColor
        spinner.hidesWhenStopped = true
        resultsView.addSubview(spinner)

        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: resultsView.topAnchor),
            header.leadingAnchor.constraint(equalTo: resultsView.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: resultsView.trailingAnchor),
            header.heightAnchor.constraint(equalToConstant: 28),
            backButton.widthAnchor.constraint(equalToConstant: 24),
            sendButton.widthAnchor.constraint(equalToConstant: 48),

            sourceCard.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 4),
            sourceCard.leadingAnchor.constraint(equalTo: resultsView.leadingAnchor),
            sourceCard.trailingAnchor.constraint(equalTo: resultsView.trailingAnchor),
            sourceCard.heightAnchor.constraint(equalToConstant: 44),
            sourceLabel.leadingAnchor.constraint(equalTo: sourceCard.leadingAnchor, constant: 10),
            sourceLabel.centerYAnchor.constraint(equalTo: sourceCard.centerYAnchor),
            sourceLabel.trailingAnchor.constraint(equalTo: refreshButton.leadingAnchor, constant: -6),
            refreshButton.trailingAnchor.constraint(equalTo: sourceCard.trailingAnchor, constant: -6),
            refreshButton.centerYAnchor.constraint(equalTo: sourceCard.centerYAnchor),
            refreshButton.widthAnchor.constraint(equalToConstant: 52),
            refreshButton.heightAnchor.constraint(equalToConstant: 28),

            recommendationLabel.topAnchor.constraint(equalTo: sourceCard.bottomAnchor, constant: 5),
            recommendationLabel.leadingAnchor.constraint(equalTo: resultsView.leadingAnchor),
            recommendationLabel.trailingAnchor.constraint(equalTo: resultsView.trailingAnchor),
            recommendationLabel.heightAnchor.constraint(equalToConstant: 18),

            diagnosticLabel.topAnchor.constraint(equalTo: recommendationLabel.bottomAnchor),
            diagnosticLabel.leadingAnchor.constraint(equalTo: resultsView.leadingAnchor),
            diagnosticLabel.trailingAnchor.constraint(equalTo: resultsView.trailingAnchor),

            resultsScrollView.topAnchor.constraint(equalTo: diagnosticLabel.bottomAnchor, constant: 2),
            resultsScrollView.leadingAnchor.constraint(equalTo: resultsView.leadingAnchor),
            resultsScrollView.trailingAnchor.constraint(equalTo: resultsView.trailingAnchor),
            resultsScrollView.bottomAnchor.constraint(equalTo: resultsView.bottomAnchor),

            suggestionsStack.topAnchor.constraint(equalTo: resultsScrollView.contentLayoutGuide.topAnchor, constant: 2),
            suggestionsStack.leadingAnchor.constraint(equalTo: resultsScrollView.contentLayoutGuide.leadingAnchor),
            suggestionsStack.trailingAnchor.constraint(equalTo: resultsScrollView.contentLayoutGuide.trailingAnchor),
            suggestionsStack.bottomAnchor.constraint(equalTo: resultsScrollView.contentLayoutGuide.bottomAnchor, constant: -2),
            suggestionsStack.widthAnchor.constraint(equalTo: resultsScrollView.frameLayoutGuide.widthAnchor),

            spinner.centerXAnchor.constraint(equalTo: resultsScrollView.centerXAnchor),
            spinner.centerYAnchor.constraint(equalTo: resultsScrollView.centerYAnchor)
        ])
    }

    private func railItems() -> [UIView] {
        let backspace = UIButton(type: .system)
        backspace.setTitle("⌫", for: .normal)
        backspace.setTitleColor(.label, for: .normal)
        backspace.titleLabel?.font = .systemFont(ofSize: 21, weight: .medium)
        backspace.backgroundColor = .secondarySystemBackground
        backspace.layer.cornerRadius = 9
        backspace.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            self.delegate?.replyBoardViewDidRequestBackspace(self)
        }, for: .touchUpInside)

        let clear = UIButton(type: .system)
        clear.setTitle("清空", for: .normal)
        clear.setTitleColor(.label, for: .normal)
        clear.titleLabel?.font = .systemFont(ofSize: 13, weight: .medium)
        clear.backgroundColor = .secondarySystemBackground
        clear.layer.cornerRadius = 9
        clear.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            self.delegate?.replyBoardViewDidRequestClear(self)
        }, for: .touchUpInside)

        let send = UIButton(type: .system)
        send.setTitle("发送", for: .normal)
        send.setTitleColor(.systemBackground, for: .normal)
        send.titleLabel?.font = .systemFont(ofSize: 13.5, weight: .semibold)
        send.backgroundColor = brandColor
        send.layer.cornerRadius = 9
        send.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            self.delegate?.replyBoardViewDidRequestSend(self)
        }, for: .touchUpInside)

        return [backspace, clear, send]
    }

    private func rebuildStyleGrid() {
        styleRowsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }

        let columns = 3
        let rowCount = max(1, (styles.count + columns - 1) / columns)
        for rowIndex in 0..<rowCount {
            var items: [UIView] = []
            for column in 0..<columns {
                let styleIndex = rowIndex * columns + column
                if styleIndex < styles.count {
                    let style = styles[styleIndex]
                    let button = UIButton(type: .system)
                    button.translatesAutoresizingMaskIntoConstraints = false
                    button.setTitle("\(style.emoji) \(style.title)", for: .normal)
                    button.setTitleColor(.label, for: .normal)
                    button.titleLabel?.font = .systemFont(ofSize: 13, weight: .medium)
                    button.titleLabel?.lineBreakMode = .byTruncatingTail
                    button.titleLabel?.adjustsFontSizeToFitWidth = true
                    button.titleLabel?.minimumScaleFactor = 0.72
                    button.backgroundColor = .secondarySystemBackground
                    button.layer.cornerRadius = 9
                    button.accessibilityLabel = style.title
                    button.accessibilityIdentifier = style.key
                    button.addAction(UIAction { [weak self] _ in
                        guard let self = self else { return }
                        self.selectedStyleKey = style.key
                        self.updateStyleSelection()
                        self.delegate?.replyBoardView(self, didSelectStyle: style)
                    }, for: .touchUpInside)
                    items.append(button)
                } else {
                    let spacer = UIView()
                    spacer.backgroundColor = .clear
                    items.append(spacer)
                }
            }
            let row = UIStackView(arrangedSubviews: items)
            row.axis = .horizontal
            row.alignment = .fill
            row.spacing = 5
            row.distribution = .fillEqually
            styleRowsStack.addArrangedSubview(row)
        }
        updateStyleSelection()
    }

    private func updateStyleSelection() {
        for row in styleRowsStack.arrangedSubviews {
            guard let rowStack = row as? UIStackView else { continue }
            for item in rowStack.arrangedSubviews {
                guard let button = item as? UIButton else { continue }
                let selected = button.accessibilityIdentifier == selectedStyleKey
                button.layer.borderWidth = selected ? 1.5 : 0
                button.layer.borderColor = brandColor.cgColor
                button.backgroundColor = selected ? brandColor.withAlphaComponent(0.14) : .secondarySystemBackground
            }
        }
    }

    private func updateContextLabels() {
        updatePasteButton()
        if context == .reply {
            screenshotButton.setTitle("截图回复", for: .normal)
        } else {
            screenshotButton.setTitle("截图识别", for: .normal)
        }
    }

    private func updatePasteButton() {
        guard !sourceText.isEmpty else {
            let title = context == .reply ? "＋ 点击此处粘贴Ta的对话" : "＋ 点击此处粘贴你想润色的话"
            pasteButton.setTitle(title, for: .normal)
            return
        }
        let preview = sourceText.replacingOccurrences(of: "\n", with: " ")
        pasteButton.setTitle("已粘贴：\(preview)", for: .normal)
    }

    private func startResultsView(style: ReplyBoardStyle) {
        stylesView.isHidden = true
        resultsView.isHidden = false
        resultTitleLabel.text = context == .reply ? "对方消息" : "我的原话"
        recommendationLabel.text = (context == .reply ? "推荐回复 · " : "推荐润色 · ") + "\(style.emoji) \(style.title)"
        sourceLabel.text = sourceText
        updateStyleSelection()
    }

    private func clearSuggestions() {
        suggestionsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        suggestionControls = []
    }

}

private final class ReplySuggestionControl: UIControl {
    private let label = UILabel()

    var isPicked: Bool = false {
        didSet {
            layer.borderWidth = isPicked ? 1.5 : 0
            layer.borderColor = UIColor.label.cgColor
            backgroundColor = isPicked ? .tertiarySystemFill : .secondarySystemBackground
        }
    }

    init(index: Int, text: String) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = .secondarySystemBackground
        layer.cornerRadius = 10
        layer.cornerCurve = .continuous

        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = text
        label.font = .systemFont(ofSize: 13.5, weight: .regular)
        label.textColor = .label
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.isUserInteractionEnabled = false
        addSubview(label)

        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: topAnchor, constant: 10),
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -10)
        ])
        accessibilityIdentifier = "suggestion-\(index)"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
