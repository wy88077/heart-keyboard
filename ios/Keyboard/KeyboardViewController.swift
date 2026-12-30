import UIKit

final class KeyboardViewController: UIInputViewController {
    private let engine = ReplyEngine()
    private let modeKeys = ["amb", "love", "friend", "soothe"]
    private let modeDefaultsKey = "heartKeyboardMode"
    private let feedback = UIImpactFeedbackGenerator(style: .light)

    private let contentView = UIView()
    private let globeButton = UIButton(type: .system)
    private let brandLabel = UILabel()
    private let readButton = UIButton(type: .system)
    private let dismissButton = UIButton(type: .system)
    private let sourceLabel = UILabel()
    private let modeControl = UISegmentedControl(items: ["暧昧", "恋爱", "朋友", "哄人"])
    private let cardView = UIView()
    private let analysisLabel = UILabel()
    private let copyButton = UIButton(type: .system)
    private let replyLabel = UILabel()
    private let previousButton = UIButton(type: .system)
    private let pageLabel = UILabel()
    private let nextButton = UIButton(type: .system)
    private let againButton = UIButton(type: .system)
    private let insertButton = UIButton(type: .system)

    private var sourceText = ""
    private var replies: [ReplyOption] = []
    private var batchPage = 0
    private var replyIndex = 0

    private var brandColor: UIColor {
        UIColor { traits in
            if traits.userInterfaceStyle == .dark {
                return UIColor(red: 1.0, green: 0.48, blue: 0.58, alpha: 1.0)
            }
            return UIColor(red: 0.914, green: 0.329, blue: 0.447, alpha: 1.0)
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        configureView()
        if !engine.isAvailable {
            showMessage("本地回复库没有加载成功，请重新安装一次。", title: "心语")
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateGlobeVisibility()
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        updateGlobeVisibility()
    }

    private func configureView() {
        view.backgroundColor = .systemBackground

        contentView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(contentView)

        let heightConstraint = contentView.heightAnchor.constraint(equalToConstant: 336)
        heightConstraint.priority = UILayoutPriority(999)

        globeButton.translatesAutoresizingMaskIntoConstraints = false
        globeButton.setImage(UIImage(systemName: "globe"), for: .normal)
        globeButton.tintColor = .label
        globeButton.backgroundColor = .tertiarySystemFill
        globeButton.layer.cornerRadius = 10
        globeButton.accessibilityLabel = "切换键盘"
        globeButton.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .touchUpInside)

        brandLabel.translatesAutoresizingMaskIntoConstraints = false
        brandLabel.text = "心语键盘"
        brandLabel.font = .systemFont(ofSize: 14.5, weight: .bold)
        brandLabel.textColor = .label

        readButton.translatesAutoresizingMaskIntoConstraints = false
        configureReadButton()
        readButton.addTarget(self, action: #selector(readClipboardTapped), for: .touchUpInside)

        dismissButton.translatesAutoresizingMaskIntoConstraints = false
        dismissButton.setImage(UIImage(systemName: "chevron.down"), for: .normal)
        dismissButton.tintColor = .label
        dismissButton.backgroundColor = .tertiarySystemFill
        dismissButton.layer.cornerRadius = 10
        dismissButton.accessibilityLabel = "收起键盘"
        dismissButton.addTarget(self, action: #selector(dismissKeyboardTapped), for: .touchUpInside)

        sourceLabel.translatesAutoresizingMaskIntoConstraints = false
        sourceLabel.text = "先复制她的话，再点右上角「读取」"
        sourceLabel.font = .systemFont(ofSize: 11, weight: .regular)
        sourceLabel.textColor = .secondaryLabel
        sourceLabel.lineBreakMode = .byTruncatingTail
        sourceLabel.numberOfLines = 1

        modeControl.translatesAutoresizingMaskIntoConstraints = false
        modeControl.selectedSegmentIndex = 0
        modeControl.selectedSegmentTintColor = brandColor
        modeControl.backgroundColor = .tertiarySystemFill
        modeControl.setTitleTextAttributes([
            .font: UIFont.systemFont(ofSize: 12, weight: .semibold),
            .foregroundColor: UIColor.white
        ], for: .selected)
        modeControl.setTitleTextAttributes([
            .font: UIFont.systemFont(ofSize: 12, weight: .medium),
            .foregroundColor: UIColor.label
        ], for: .normal)
        modeControl.accessibilityLabel = "选择回复语气"
        modeControl.addTarget(self, action: #selector(modeChanged), for: .valueChanged)
        if let savedMode = UserDefaults.standard.string(forKey: modeDefaultsKey),
           let savedIndex = modeKeys.firstIndex(of: savedMode) {
            modeControl.selectedSegmentIndex = savedIndex
        }

        cardView.translatesAutoresizingMaskIntoConstraints = false
        cardView.backgroundColor = .secondarySystemBackground
        cardView.layer.cornerRadius = 16
        cardView.layer.cornerCurve = .continuous
        cardView.clipsToBounds = true

        analysisLabel.translatesAutoresizingMaskIntoConstraints = false
        analysisLabel.text = titleText
        analysisLabel.font = .systemFont(ofSize: 10.5, weight: .semibold)
        analysisLabel.textColor = .secondaryLabel
        analysisLabel.lineBreakMode = .byTruncatingTail
        analysisLabel.numberOfLines = 1
        analysisLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        copyButton.translatesAutoresizingMaskIntoConstraints = false
        copyButton.setTitle("复制", for: .normal)
        copyButton.setTitleColor(brandColor, for: .normal)
        copyButton.titleLabel?.font = .systemFont(ofSize: 11, weight: .semibold)
        copyButton.backgroundColor = brandColor.withAlphaComponent(0.10)
        copyButton.layer.cornerRadius = 11
        copyButton.accessibilityLabel = "复制当前回复"
        copyButton.addTarget(self, action: #selector(copyTapped), for: .touchUpInside)

        replyLabel.translatesAutoresizingMaskIntoConstraints = false
        replyLabel.numberOfLines = 5
        replyLabel.lineBreakMode = .byTruncatingTail
        replyLabel.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        replyLabel.attributedText = styledText("复制她的话，点右上角「读取」。我会给你 3 条不同风格的高情商回复。")

        previousButton.translatesAutoresizingMaskIntoConstraints = false
        previousButton.setImage(UIImage(systemName: "chevron.left"), for: .normal)
        previousButton.tintColor = .label
        previousButton.backgroundColor = .tertiarySystemFill
        previousButton.layer.cornerRadius = 10
        previousButton.accessibilityLabel = "上一条回复"
        previousButton.addTarget(self, action: #selector(previousTapped), for: .touchUpInside)

        pageLabel.translatesAutoresizingMaskIntoConstraints = false
        pageLabel.text = "0/0"
        pageLabel.font = .systemFont(ofSize: 10.5, weight: .medium)
        pageLabel.textColor = .secondaryLabel
        pageLabel.textAlignment = .center

        nextButton.translatesAutoresizingMaskIntoConstraints = false
        nextButton.setImage(UIImage(systemName: "chevron.right"), for: .normal)
        nextButton.tintColor = .label
        nextButton.backgroundColor = .tertiarySystemFill
        nextButton.layer.cornerRadius = 10
        nextButton.accessibilityLabel = "下一条回复"
        nextButton.addTarget(self, action: #selector(nextTapped), for: .touchUpInside)

        againButton.translatesAutoresizingMaskIntoConstraints = false
        againButton.setTitle("换一批", for: .normal)
        againButton.setTitleColor(.label, for: .normal)
        againButton.titleLabel?.font = .systemFont(ofSize: 12, weight: .semibold)
        againButton.backgroundColor = .tertiarySystemFill
        againButton.layer.cornerRadius = 10
        againButton.accessibilityLabel = "换一批回复"
        againButton.addTarget(self, action: #selector(againTapped), for: .touchUpInside)

        insertButton.translatesAutoresizingMaskIntoConstraints = false
        insertButton.setTitle("填入输入框", for: .normal)
        insertButton.setTitleColor(.white, for: .normal)
        insertButton.titleLabel?.font = .systemFont(ofSize: 13.5, weight: .semibold)
        insertButton.backgroundColor = brandColor
        insertButton.layer.cornerRadius = 11
        insertButton.accessibilityLabel = "把当前回复填入输入框"
        insertButton.addTarget(self, action: #selector(insertTapped), for: .touchUpInside)
        insertButton.setContentHuggingPriority(.defaultLow, for: .horizontal)
        insertButton.setContentCompressionResistancePriority(.required, for: .horizontal)

        cardView.addSubview(analysisLabel)
        cardView.addSubview(copyButton)
        cardView.addSubview(replyLabel)

        let headerStack = UIStackView(arrangedSubviews: [globeButton, brandLabel])
        headerStack.translatesAutoresizingMaskIntoConstraints = false
        headerStack.axis = .horizontal
        headerStack.alignment = .center
        headerStack.spacing = 6

        let bottomStack = UIStackView(arrangedSubviews: [
            previousButton, pageLabel, nextButton, againButton, insertButton
        ])
        bottomStack.translatesAutoresizingMaskIntoConstraints = false
        bottomStack.axis = .horizontal
        bottomStack.alignment = .center
        bottomStack.spacing = 6
        bottomStack.distribution = .fill

        contentView.addSubview(headerStack)
        contentView.addSubview(readButton)
        contentView.addSubview(dismissButton)
        contentView.addSubview(sourceLabel)
        contentView.addSubview(modeControl)
        contentView.addSubview(cardView)
        contentView.addSubview(bottomStack)

        NSLayoutConstraint.activate([
            contentView.topAnchor.constraint(equalTo: view.topAnchor),
            contentView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            contentView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            heightConstraint,

            globeButton.widthAnchor.constraint(equalToConstant: 34),
            globeButton.heightAnchor.constraint(equalToConstant: 34),

        headerStack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 8),
        headerStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 10),
        headerStack.heightAnchor.constraint(equalToConstant: 34),
        headerStack.trailingAnchor.constraint(lessThanOrEqualTo: dismissButton.leadingAnchor, constant: -6),

        readButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -10),
        readButton.centerYAnchor.constraint(equalTo: headerStack.centerYAnchor),
        readButton.heightAnchor.constraint(equalToConstant: 32),

        dismissButton.trailingAnchor.constraint(equalTo: readButton.leadingAnchor, constant: -6),
        dismissButton.centerYAnchor.constraint(equalTo: headerStack.centerYAnchor),
        dismissButton.widthAnchor.constraint(equalToConstant: 30),
        dismissButton.heightAnchor.constraint(equalToConstant: 32),

            sourceLabel.topAnchor.constraint(equalTo: headerStack.bottomAnchor, constant: 3),
            sourceLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 10),
            sourceLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -10),
            sourceLabel.heightAnchor.constraint(equalToConstant: 16),

            modeControl.topAnchor.constraint(equalTo: sourceLabel.bottomAnchor, constant: 4),
            modeControl.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 10),
            modeControl.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -10),
            modeControl.heightAnchor.constraint(equalToConstant: 32),

            cardView.topAnchor.constraint(equalTo: modeControl.bottomAnchor, constant: 6),
            cardView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 10),
            cardView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -10),
            cardView.bottomAnchor.constraint(equalTo: bottomStack.topAnchor, constant: -6),

            analysisLabel.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 10),
            analysisLabel.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 12),
            analysisLabel.trailingAnchor.constraint(lessThanOrEqualTo: copyButton.leadingAnchor, constant: -6),

            copyButton.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -10),
            copyButton.centerYAnchor.constraint(equalTo: analysisLabel.centerYAnchor),
            copyButton.widthAnchor.constraint(equalToConstant: 50),
            copyButton.heightAnchor.constraint(equalToConstant: 26),

            replyLabel.topAnchor.constraint(equalTo: analysisLabel.bottomAnchor, constant: 6),
            replyLabel.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 12),
            replyLabel.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -12),
            replyLabel.bottomAnchor.constraint(lessThanOrEqualTo: cardView.bottomAnchor, constant: -10),

            previousButton.widthAnchor.constraint(equalToConstant: 30),
            previousButton.heightAnchor.constraint(equalToConstant: 36),
            pageLabel.widthAnchor.constraint(equalToConstant: 26),
            nextButton.widthAnchor.constraint(equalToConstant: 30),
            nextButton.heightAnchor.constraint(equalToConstant: 36),
            againButton.widthAnchor.constraint(equalToConstant: 56),
            againButton.heightAnchor.constraint(equalToConstant: 36),
            insertButton.heightAnchor.constraint(equalToConstant: 36),

            bottomStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 10),
            bottomStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -10),
            bottomStack.bottomAnchor.constraint(equalTo: contentView.safeAreaLayoutGuide.bottomAnchor, constant: -4),
            bottomStack.heightAnchor.constraint(equalToConstant: 36)
        ])

        copyButton.isHidden = true
        updateActionButtons()
        updateGlobeVisibility()
        feedback.prepare()
    }

    private var titleText: String {
        "心语 · 高情商回复"
    }

    private func configureReadButton() {
        var configuration = UIButton.Configuration.filled()
        configuration.title = "读取"
        configuration.image = UIImage(systemName: "doc.on.clipboard")
        configuration.imagePadding = 4
        configuration.cornerStyle = .capsule
        configuration.baseBackgroundColor = brandColor.withAlphaComponent(0.11)
        configuration.baseForegroundColor = brandColor
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 10, bottom: 6, trailing: 10)
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = UIFont.systemFont(ofSize: 12, weight: .semibold)
            return outgoing
        }
        readButton.configuration = configuration
    }

    private func updateGlobeVisibility() {
        globeButton.isHidden = !needsInputModeSwitchKey
    }

    private func updateActionButtons() {
        let hasReplies = !replies.isEmpty
        previousButton.isEnabled = hasReplies && replies.count > 1
        nextButton.isEnabled = hasReplies && replies.count > 1
        againButton.isEnabled = hasReplies
        insertButton.isEnabled = hasReplies
        insertButton.alpha = hasReplies ? 1.0 : 0.45
        copyButton.isHidden = !hasReplies
    }

    private func styledText(_ text: String) -> NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = 2.5
        paragraph.lineBreakMode = .byTruncatingTail
        return NSAttributedString(string: text, attributes: [
            .font: UIFont.systemFont(ofSize: 15, weight: .regular),
            .foregroundColor: UIColor.label,
            .paragraphStyle: paragraph
        ])
    }

    private func showMessage(_ message: String, title: String) {
        replies = []
        replyIndex = 0
        analysisLabel.text = title
        replyLabel.attributedText = styledText(message)
        pageLabel.text = "0/0"
        updateActionButtons()
    }

    private func currentModeKey() -> String {
        let index = min(max(modeControl.selectedSegmentIndex, 0), modeKeys.count - 1)
        return modeKeys[index]
    }

    private func generateReplies() {
        guard !sourceText.isEmpty else {
            return
        }
        guard engine.isAvailable else {
            showMessage("本地回复库没有加载成功，请重新安装一次。", title: "生成失败")
            return
        }
        guard let payload = engine.generate(
            message: sourceText,
            mode: currentModeKey(),
            page: batchPage
        ), payload.ok, !payload.replies.isEmpty else {
            showMessage("这次没有生成成功，请重新读取一次。", title: "生成失败")
            return
        }

        replies = payload.replies
        replyIndex = 0
        analysisLabel.text = payload.analysis
        renderCurrentReply()
    }

    private func renderCurrentReply() {
        guard replies.indices.contains(replyIndex) else {
            showMessage("没有可用的回复，请重新读取一次。", title: "生成失败")
            return
        }

        let reply = replies[replyIndex]
        replyLabel.attributedText = styledText(reply.text)
        pageLabel.text = "\(replyIndex + 1)/\(replies.count)"
        updateActionButtons()
    }

    @objc private func readClipboardTapped() {
        guard
            let raw = UIPasteboard.general.string?.trimmingCharacters(in: .whitespacesAndNewlines),
            !raw.isEmpty
        else {
            showMessage(
                "没读到文字。请确认已经复制她的话，并打开 设置 → 键盘 → 心语键盘 → 允许完全访问。",
                title: "读取失败"
            )
            return
        }

        sourceText = String(raw.prefix(1000))
        let preview = sourceText.replacingOccurrences(of: "\n", with: " ")
        sourceLabel.text = "已读取：" + preview
        batchPage = 0
        replyIndex = 0
        feedback.impactOccurred()
        generateReplies()
    }

    @objc private func dismissKeyboardTapped() {
        dismissKeyboard()
    }

    @objc private func modeChanged() {
        UserDefaults.standard.set(currentModeKey(), forKey: modeDefaultsKey)
        guard !sourceText.isEmpty else {
            return
        }
        batchPage = 0
        replyIndex = 0
        generateReplies()
    }

    @objc private func previousTapped() {
        guard replies.count > 1 else {
            return
        }
        replyIndex = (replyIndex - 1 + replies.count) % replies.count
        feedback.impactOccurred()
        renderCurrentReply()
    }

    @objc private func nextTapped() {
        guard replies.count > 1 else {
            return
        }
        replyIndex = (replyIndex + 1) % replies.count
        feedback.impactOccurred()
        renderCurrentReply()
    }

    @objc private func againTapped() {
        guard !replies.isEmpty else {
            return
        }
        batchPage = (batchPage + 1) % 6
        replyIndex = 0
        feedback.impactOccurred()
        generateReplies()
    }

    @objc private func copyTapped() {
        guard replies.indices.contains(replyIndex) else {
            return
        }
        UIPasteboard.general.string = replies[replyIndex].text
        feedback.impactOccurred()
        copyButton.setTitle("已复制", for: .normal)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
            self?.copyButton.setTitle("复制", for: .normal)
        }
    }

    @objc private func insertTapped() {
        guard replies.indices.contains(replyIndex) else {
            return
        }
        textDocumentProxy.insertText(replies[replyIndex].text)
        feedback.impactOccurred()
        insertButton.setTitle("已填入", for: .normal)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
            self?.insertButton.setTitle("填入输入框", for: .normal)
        }
    }
}
