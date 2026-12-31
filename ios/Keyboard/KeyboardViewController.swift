import UIKit

private struct AIProvider {
    let name: String
    let url: URL
    let model: String
    let authorization: String?
    let extraHeaders: [String: String]
    let extraBody: [String: Any]
}

private struct AIResult {
    let analysis: String
    let replies: [ReplyOption]
    let provider: String
}

private enum KeyboardPane: Int {
    case reply = 0
    case polish = 1
    case typing = 2
}

final class KeyboardViewController: UIInputViewController {
    private struct SettingOption {
        let key: String
        let label: String
    }

    private let engine = ReplyEngine()
    private let modeKeys = ["amb", "love", "friend", "soothe"]
    private let modeLabels = ["暧昧", "恋爱", "朋友", "哄人"]
    private let modeDefaultsKey = "heartKeyboardMode"
    private let intentDefaultsKey = "heartKeyboardIntent"
    private let lengthDefaultsKey = "heartKeyboardLength"
    private let styleDefaultsKey = "heartKeyboardStyle"
    private let personalityDefaultsKey = "heartKeyboardPersonality"
    private let emojiDefaultsKey = "heartKeyboardEmoji"
    private let recentDefaultsKey = "heartKeyboardRecent"
    private let countDefaultsKey = "heartKeyboardCount"
    private let aiEnabledDefaultsKey = "heartKeyboardAIEnabled"
    private let aiKeyDefaultsKey = "heartKeyboardZhipuKey"
    private let deepSeekKeyDefaultsKey = "heartKeyboardDeepSeekKey"
    private let typingModeDefaultsKey = "heartKeyboardTypingMode"
    private let keyboardPaneDefaultsKey = "heartKeyboardPane"
    private let typingLayoutDefaultsKey = "heartKeyboardTypingLayout"
    private let keyboardHeightDefaultsKey = "heartKeyboardHeight"
    private let keyboardSkinDefaultsKey = "heartKeyboardSkin"
    private let feedback = UIImpactFeedbackGenerator(style: .light)
    private let notificationFeedback = UINotificationFeedbackGenerator()

    private let intentOptions: [SettingOption] = [
        SettingOption(key: "auto", label: "自动识别"),
        SettingOption(key: "coquettish", label: "撒娇"),
        SettingOption(key: "apologize", label: "道歉"),
        SettingOption(key: "invite", label: "约见面"),
        SettingOption(key: "refuse", label: "拒绝"),
        SettingOption(key: "makeup", label: "冷战和好"),
        SettingOption(key: "simp", label: "舔狗")
    ]

    private let personalityOptions: [SettingOption] = [
        SettingOption(key: "default", label: "默认"),
        SettingOption(key: "sensitive", label: "敏感细腻"),
        SettingOption(key: "slow", label: "理性慢热"),
        SettingOption(key: "lively", label: "活泼直率"),
        SettingOption(key: "direct", label: "直来直往"),
        SettingOption(key: "independent", label: "独立有主见"),
        SettingOption(key: "clingy", label: "爱撒娇"),
        SettingOption(key: "tough", label: "嘴硬心软")
    ]

    private let lengthKeys = ["short", "normal", "triple"]
    private let lengthLabels = ["短句", "标准", "三连发"]
    private let styleKeys = ["restrained", "natural", "direct"]
    private let styleLabels = ["克制", "自然", "直球"]

    private let contentView = UIView()
    private let typingModeControl = UISegmentedControl(items: ["帮你回", "帮润色", "输入法"])
    private let headerStack = UIStackView()
    private let bottomStack = UIStackView()
    private let globeButton = UIButton(type: .system)
    private let brandLabel = UILabel()
    private let readButton = UIButton(type: .system)
    private let inputModeButton = UIButton(type: .system)
    private let resizeButton = UIButton(type: .system)
    private let dismissButton = UIButton(type: .system)
    private let settingsButton = UIButton(type: .system)
    private let sourceLabel = UILabel()
    private let modeControl = UISegmentedControl(items: ["暧昧", "恋爱", "朋友", "哄人"])
    private let cardView = UIView()
    private let analysisLabel = UILabel()
    private let copyButton = UIButton(type: .system)
    private let allButton = UIButton(type: .system)
    private let replyLabel = UILabel()
    private let previousButton = UIButton(type: .system)
    private let pageLabel = UILabel()
    private let nextButton = UIButton(type: .system)
    private let againButton = UIButton(type: .system)
    private let insertButton = UIButton(type: .system)
    private let inputControlsStack = UIStackView()
    private let backspaceButton = UIButton(type: .system)
    private let sendButton = UIButton(type: .system)

    private lazy var typingView: TypingKeyboardView = {
        let view = TypingKeyboardView(skin: keyboardSkin)
        view.delegate = self
        return view
    }()
    private lazy var boardView: ReplyBoardView = {
        let view = ReplyBoardView(brandColor: brandColor, styles: ReplyBoardStyle.all)
        view.delegate = self
        return view
    }()
    private lazy var candidatePanelView: CandidatePanelView = {
        let view = CandidatePanelView()
        view.delegate = self
        return view
    }()
    private lazy var inputModePanelView: InputModePanelView = {
        let view = InputModePanelView()
        view.delegate = self
        return view
    }()
    private lazy var pinyinBridge = PinyinBridge()

    private let settingsView = UIView()
    private let intentButton = UIButton(type: .system)
    private let personalityButton = UIButton(type: .system)
    private let lengthControl = UISegmentedControl(items: ["短句", "标准", "三连发"])
    private let styleControl = UISegmentedControl(items: ["克制", "自然", "直球"])
    private let countControl = UISegmentedControl(items: ["3条", "6条"])
    private let emojiSwitch = UISwitch()
    private let aiSwitch = UISwitch()
    private let aiKeyButton = UIButton(type: .system)
    private let allCandidatesView = UIView()
    private let allCandidatesScrollView = UIScrollView()
    private let allCandidatesStack = UIStackView()

    private var sourceText = ""
    private var replies: [ReplyOption] = []
    private var batchPage = 0
    private var replyIndex = 0
    private var tripleIndex = 0

    private var settingsIntent = "auto"
    private var settingsLength = "normal"
    private var settingsStyle = "natural"
    private var settingsPersonality = "default"
    private var settingsEmoji = false
    private var settingsCount = 6
    private var aiEnabled = true
    private var aiKey = ""
    private var deepSeekKey = ""
    private var aiRequestTask: URLSessionDataTask?
    private var aiRequestID = UUID()
    private var aiFailures: [String] = []
    private var aiFailureDiagnostic: String?
    private var deleteDelayTimer: Timer?
    private var deleteRepeatTimer: Timer?
    private var aiKeyTitleResetWorkItem: DispatchWorkItem?
    private let loadingIndicator = UIActivityIndicatorView(style: .medium)
    private var recentReplies: [String] = []
    private var keyboardPane: KeyboardPane = .typing
    private var lastPinyinState: PinyinState?
    private var boardStyleKey = "gaoqing"
    private var lastInsertedBoardReply: String?
    private var boardRequestContext: ReplyBoardContext = .reply
    private var typingLayoutMode: TypingMode = .pinyin9
    private var keyboardHeight: CGFloat = 366
    private var keyboardSkin: KeyboardSkin = .mono
    private var resizeStartHeight: CGFloat = 366
    private var contentHeightConstraint: NSLayoutConstraint?

    private var insertResetWorkItem: DispatchWorkItem?
    private var copyResetWorkItem: DispatchWorkItem?

    private var brandColor: UIColor {
        UIColor { traits in
            traits.userInterfaceStyle == .dark ? .white : .black
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        loadSettings()
        configureView()
        if !engine.isAvailable {
            showMessage("本地回复库没有加载成功，请重新安装一次。", title: "只愿")
        }
    }

    deinit {
        deleteDelayTimer?.invalidate()
        deleteRepeatTimer?.invalidate()
        aiRequestTask?.cancel()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateGlobeVisibility()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        candidatePanelView.isHidden = true
        inputModePanelView.isHidden = true
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        updateGlobeVisibility()
    }

    private func configureView() {
        view.backgroundColor = .systemBackground

        contentView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(contentView)

        let heightConstraint = contentView.heightAnchor.constraint(equalToConstant: keyboardHeight)
        heightConstraint.priority = UILayoutPriority(999)
        contentHeightConstraint = heightConstraint

        typingModeControl.translatesAutoresizingMaskIntoConstraints = false
        typingModeControl.selectedSegmentIndex = keyboardPane.rawValue
        typingModeControl.selectedSegmentTintColor = brandColor
        typingModeControl.backgroundColor = .tertiarySystemFill
        typingModeControl.setTitleTextAttributes([
            .font: UIFont.systemFont(ofSize: 12, weight: .semibold),
            .foregroundColor: UIColor.systemBackground
        ], for: .selected)
        typingModeControl.setTitleTextAttributes([
            .font: UIFont.systemFont(ofSize: 12, weight: .medium),
            .foregroundColor: UIColor.label
        ], for: .normal)
        typingModeControl.accessibilityLabel = "切换帮你回、帮润色或输入法"
        typingModeControl.addAction(UIAction { [weak self] _ in
            self?.keyboardPaneChanged()
        }, for: .valueChanged)

        globeButton.translatesAutoresizingMaskIntoConstraints = false
        globeButton.setImage(UIImage(systemName: "globe"), for: .normal)
        globeButton.tintColor = .label
        globeButton.backgroundColor = .tertiarySystemFill
        globeButton.layer.cornerRadius = 10
        globeButton.accessibilityLabel = "切换键盘"
        globeButton.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .touchUpInside)

        brandLabel.translatesAutoresizingMaskIntoConstraints = false
        brandLabel.text = "只愿"
        brandLabel.font = .systemFont(ofSize: 14.5, weight: .bold)
        brandLabel.textColor = .label

        inputModeButton.translatesAutoresizingMaskIntoConstraints = false
        inputModeButton.setImage(UIImage(systemName: "keyboard"), for: .normal)
        inputModeButton.tintColor = .label
        inputModeButton.backgroundColor = .tertiarySystemFill
        inputModeButton.layer.cornerRadius = 9
        inputModeButton.accessibilityLabel = "输入方式"
        inputModeButton.addAction(UIAction { [weak self] _ in
            self?.inputModePanelTapped()
        }, for: .touchUpInside)

        resizeButton.translatesAutoresizingMaskIntoConstraints = false
        resizeButton.setImage(UIImage(systemName: "arrow.up.and.down"), for: .normal)
        resizeButton.tintColor = .label
        resizeButton.backgroundColor = .tertiarySystemFill
        resizeButton.layer.cornerRadius = 9
        resizeButton.accessibilityLabel = "上下拖动调整键盘高度"
        resizeButton.addGestureRecognizer(UIPanGestureRecognizer(target: self, action: #selector(handleResizePan(_:))))

        dismissButton.translatesAutoresizingMaskIntoConstraints = false
        dismissButton.setImage(UIImage(systemName: "chevron.down"), for: .normal)
        dismissButton.tintColor = .label
        dismissButton.backgroundColor = .tertiarySystemFill
        dismissButton.layer.cornerRadius = 10
        dismissButton.accessibilityLabel = "收起键盘"
        dismissButton.addTarget(self, action: #selector(dismissKeyboardTapped), for: .touchUpInside)

        settingsButton.translatesAutoresizingMaskIntoConstraints = false
        settingsButton.setImage(UIImage(systemName: "gearshape.fill"), for: .normal)
        settingsButton.tintColor = .label
        settingsButton.backgroundColor = .tertiarySystemFill
        settingsButton.layer.cornerRadius = 10
        settingsButton.accessibilityLabel = "更多设置"
        settingsButton.addTarget(self, action: #selector(settingsTapped), for: .touchUpInside)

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
            .foregroundColor: UIColor.systemBackground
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

        allButton.translatesAutoresizingMaskIntoConstraints = false
        allButton.setTitle("全部", for: .normal)
        allButton.setTitleColor(brandColor, for: .normal)
        allButton.titleLabel?.font = .systemFont(ofSize: 11, weight: .semibold)
        allButton.backgroundColor = brandColor.withAlphaComponent(0.10)
        allButton.layer.cornerRadius = 11
        allButton.accessibilityLabel = "查看全部候选回复"
        allButton.addTarget(self, action: #selector(allCandidatesTapped), for: .touchUpInside)

        replyLabel.translatesAutoresizingMaskIntoConstraints = false
        replyLabel.numberOfLines = 6
        replyLabel.lineBreakMode = .byTruncatingTail
        replyLabel.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        replyLabel.attributedText = styledText("复制她的话，点右上角「读取」。我会给你多条不同风格的高情商回复。")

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
        insertButton.setTitleColor(.systemBackground, for: .normal)
        insertButton.titleLabel?.font = .systemFont(ofSize: 13.5, weight: .semibold)
        insertButton.backgroundColor = brandColor
        insertButton.layer.cornerRadius = 11
        insertButton.accessibilityLabel = "把当前回复填入输入框"
        insertButton.addTarget(self, action: #selector(insertTapped), for: .touchUpInside)
        insertButton.setContentHuggingPriority(.defaultLow, for: .horizontal)
        insertButton.setContentCompressionResistancePriority(.required, for: .horizontal)

        backspaceButton.translatesAutoresizingMaskIntoConstraints = false
        backspaceButton.setImage(UIImage(systemName: "delete.left"), for: .normal)
        backspaceButton.tintColor = .label
        backspaceButton.backgroundColor = .tertiarySystemFill
        backspaceButton.layer.cornerRadius = 10
        backspaceButton.accessibilityLabel = "删除输入框里的文字"
        backspaceButton.addTarget(self, action: #selector(backspaceTouchDown), for: .touchDown)
        backspaceButton.addTarget(
            self,
            action: #selector(backspaceTouchUp),
            for: [.touchUpInside, .touchUpOutside, .touchCancel]
        )

        sendButton.translatesAutoresizingMaskIntoConstraints = false
        sendButton.setTitle("发送", for: .normal)
        sendButton.setTitleColor(.systemBackground, for: .normal)
        sendButton.titleLabel?.font = .systemFont(ofSize: 13.5, weight: .semibold)
        sendButton.backgroundColor = brandColor
        sendButton.layer.cornerRadius = 11
        sendButton.accessibilityLabel = "发送输入框里的文字"
        sendButton.addTarget(self, action: #selector(sendTapped), for: .touchUpInside)
        sendButton.setContentHuggingPriority(.defaultLow, for: .horizontal)
        sendButton.setContentCompressionResistancePriority(.required, for: .horizontal)

        inputControlsStack.translatesAutoresizingMaskIntoConstraints = false
        inputControlsStack.axis = .vertical
        inputControlsStack.alignment = .fill
        inputControlsStack.spacing = 6
        inputControlsStack.distribution = .fill
        inputControlsStack.addArrangedSubview(backspaceButton)
        inputControlsStack.addArrangedSubview(sendButton)

        cardView.addSubview(analysisLabel)
        cardView.addSubview(copyButton)
        cardView.addSubview(allButton)
        cardView.addSubview(replyLabel)

        loadingIndicator.translatesAutoresizingMaskIntoConstraints = false
        loadingIndicator.color = brandColor
        loadingIndicator.hidesWhenStopped = true
        cardView.addSubview(loadingIndicator)

        headerStack.translatesAutoresizingMaskIntoConstraints = false
        headerStack.axis = .horizontal
        headerStack.alignment = .center
        headerStack.spacing = 6
        headerStack.addArrangedSubview(globeButton)
        headerStack.addArrangedSubview(brandLabel)
        headerStack.addArrangedSubview(inputModeButton)
        headerStack.addArrangedSubview(resizeButton)

        typingView.isHidden = true

        bottomStack.translatesAutoresizingMaskIntoConstraints = false
        bottomStack.axis = .horizontal
        bottomStack.alignment = .center
        bottomStack.spacing = 6
        bottomStack.distribution = .fill
        bottomStack.addArrangedSubview(previousButton)
        bottomStack.addArrangedSubview(pageLabel)
        bottomStack.addArrangedSubview(nextButton)
        bottomStack.addArrangedSubview(againButton)
        bottomStack.addArrangedSubview(insertButton)

        contentView.addSubview(headerStack)
        contentView.addSubview(typingModeControl)
        contentView.addSubview(dismissButton)
        contentView.addSubview(settingsButton)
        contentView.addSubview(sourceLabel)
        contentView.addSubview(modeControl)
        contentView.addSubview(cardView)
        contentView.addSubview(bottomStack)
        contentView.addSubview(inputControlsStack)
        contentView.addSubview(typingView)
        contentView.addSubview(boardView)
        contentView.addSubview(candidatePanelView)
        contentView.addSubview(inputModePanelView)

        NSLayoutConstraint.activate([
            contentView.topAnchor.constraint(equalTo: view.topAnchor),
            contentView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            contentView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            heightConstraint,

            globeButton.widthAnchor.constraint(equalToConstant: 34),
            globeButton.heightAnchor.constraint(equalToConstant: 34),
            inputModeButton.widthAnchor.constraint(equalToConstant: 28),
            inputModeButton.heightAnchor.constraint(equalToConstant: 28),
            resizeButton.widthAnchor.constraint(equalToConstant: 28),
            resizeButton.heightAnchor.constraint(equalToConstant: 28),

            typingModeControl.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            typingModeControl.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            typingModeControl.widthAnchor.constraint(equalToConstant: 224),
            typingModeControl.heightAnchor.constraint(equalToConstant: 28),

            headerStack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 38),
            headerStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 10),
            headerStack.heightAnchor.constraint(equalToConstant: 34),
            headerStack.trailingAnchor.constraint(lessThanOrEqualTo: settingsButton.leadingAnchor, constant: -6),

            dismissButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -10),
            dismissButton.centerYAnchor.constraint(equalTo: headerStack.centerYAnchor),
            dismissButton.widthAnchor.constraint(equalToConstant: 30),
            dismissButton.heightAnchor.constraint(equalToConstant: 32),

            settingsButton.trailingAnchor.constraint(equalTo: dismissButton.leadingAnchor, constant: -6),
            settingsButton.centerYAnchor.constraint(equalTo: headerStack.centerYAnchor),
            settingsButton.widthAnchor.constraint(equalToConstant: 30),
            settingsButton.heightAnchor.constraint(equalToConstant: 32),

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
            cardView.trailingAnchor.constraint(equalTo: inputControlsStack.leadingAnchor, constant: -6),
            cardView.bottomAnchor.constraint(equalTo: bottomStack.topAnchor, constant: -6),

            analysisLabel.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 10),
            analysisLabel.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 12),
            analysisLabel.trailingAnchor.constraint(lessThanOrEqualTo: allButton.leadingAnchor, constant: -6),

            copyButton.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -10),
            copyButton.centerYAnchor.constraint(equalTo: analysisLabel.centerYAnchor),
            copyButton.widthAnchor.constraint(equalToConstant: 50),
            copyButton.heightAnchor.constraint(equalToConstant: 26),

            allButton.trailingAnchor.constraint(equalTo: copyButton.leadingAnchor, constant: -6),
            allButton.centerYAnchor.constraint(equalTo: analysisLabel.centerYAnchor),
            allButton.widthAnchor.constraint(equalToConstant: 42),
            allButton.heightAnchor.constraint(equalToConstant: 26),

            loadingIndicator.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -14),
            loadingIndicator.centerYAnchor.constraint(equalTo: analysisLabel.centerYAnchor),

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
            bottomStack.trailingAnchor.constraint(equalTo: inputControlsStack.leadingAnchor, constant: -6),
            bottomStack.bottomAnchor.constraint(equalTo: contentView.safeAreaLayoutGuide.bottomAnchor, constant: -4),
            bottomStack.heightAnchor.constraint(equalToConstant: 36),

            inputControlsStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -10),
            inputControlsStack.bottomAnchor.constraint(equalTo: bottomStack.bottomAnchor),
            inputControlsStack.widthAnchor.constraint(equalToConstant: 46),
            inputControlsStack.heightAnchor.constraint(equalToConstant: 78),

            backspaceButton.heightAnchor.constraint(equalToConstant: 36),
            sendButton.heightAnchor.constraint(equalToConstant: 36),

            typingView.topAnchor.constraint(equalTo: headerStack.bottomAnchor, constant: 4),
            typingView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 8),
            typingView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -8),
            typingView.bottomAnchor.constraint(equalTo: contentView.safeAreaLayoutGuide.bottomAnchor, constant: -4),

            boardView.topAnchor.constraint(equalTo: headerStack.bottomAnchor, constant: 4),
            boardView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 8),
            boardView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -8),
            boardView.bottomAnchor.constraint(equalTo: contentView.safeAreaLayoutGuide.bottomAnchor, constant: -4),

            candidatePanelView.topAnchor.constraint(equalTo: headerStack.bottomAnchor, constant: 4),
            candidatePanelView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 8),
            candidatePanelView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -8),
            candidatePanelView.bottomAnchor.constraint(equalTo: contentView.safeAreaLayoutGuide.bottomAnchor, constant: -4),

            inputModePanelView.topAnchor.constraint(equalTo: contentView.topAnchor),
            inputModePanelView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            inputModePanelView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            inputModePanelView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor)
        ])

        configureSettingsView()
        configureAllCandidatesView()

        copyButton.isHidden = true
        updateActionButtons()
        updateGlobeVisibility()
        typingView.setMode(typingLayoutMode)
        updateKeyboardPane()
        applySkinToChrome(keyboardSkin)
        feedback.prepare()
    }

    private func applySkinToChrome(_ skin: KeyboardSkin) {
        view.backgroundColor = skin.background
        contentView.backgroundColor = skin.background
        brandLabel.textColor = skin.text
        sourceLabel.textColor = skin.secondaryText

        let headerButtons = [globeButton, inputModeButton, resizeButton, dismissButton, settingsButton]
        for button in headerButtons {
            button.tintColor = skin.text
            button.backgroundColor = skin.controlBackground
        }

        typingModeControl.selectedSegmentTintColor = skin.accent
        typingModeControl.backgroundColor = skin.controlBackground
        typingModeControl.setTitleTextAttributes([
            .font: UIFont.systemFont(ofSize: 12, weight: .semibold),
            .foregroundColor: skin.accentText
        ], for: .selected)
        typingModeControl.setTitleTextAttributes([
            .font: UIFont.systemFont(ofSize: 12, weight: .medium),
            .foregroundColor: skin.text
        ], for: .normal)
    }

    private var titleText: String {
        "只愿 · 高情商回复"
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

    private func configureSettingsView() {
        settingsView.translatesAutoresizingMaskIntoConstraints = false
        settingsView.backgroundColor = .systemBackground
        settingsView.isHidden = true
        contentView.addSubview(settingsView)

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = "只愿设置"
        titleLabel.font = .systemFont(ofSize: 16, weight: .bold)
        titleLabel.textColor = .label

        let doneButton = UIButton(type: .system)
        doneButton.translatesAutoresizingMaskIntoConstraints = false
        doneButton.setTitle("完成", for: .normal)
        doneButton.setTitleColor(.systemBackground, for: .normal)
        doneButton.titleLabel?.font = .systemFont(ofSize: 12.5, weight: .semibold)
        doneButton.backgroundColor = brandColor
        doneButton.layer.cornerRadius = 9
        doneButton.addTarget(self, action: #selector(settingsDoneTapped), for: .touchUpInside)

        styleMenuButton(intentButton)
        styleMenuButton(personalityButton)
        intentButton.addTarget(self, action: #selector(intentButtonTapped), for: .touchUpInside)
        personalityButton.addTarget(self, action: #selector(personalityButtonTapped), for: .touchUpInside)

        styleSettingsSegmented(lengthControl)
        styleSettingsSegmented(styleControl)
        styleSettingsSegmented(countControl)
        lengthControl.addTarget(self, action: #selector(lengthChanged), for: .valueChanged)
        styleControl.addTarget(self, action: #selector(styleChanged), for: .valueChanged)
        countControl.addTarget(self, action: #selector(countChanged), for: .valueChanged)

        emojiSwitch.translatesAutoresizingMaskIntoConstraints = false
        emojiSwitch.onTintColor = brandColor
        emojiSwitch.addTarget(self, action: #selector(emojiChanged), for: .valueChanged)

        aiSwitch.translatesAutoresizingMaskIntoConstraints = false
        aiSwitch.onTintColor = brandColor
        aiSwitch.addTarget(self, action: #selector(aiSwitchChanged), for: .valueChanged)

        aiKeyButton.translatesAutoresizingMaskIntoConstraints = false
        aiKeyButton.setTitle("粘贴Key", for: .normal)
        aiKeyButton.setTitleColor(brandColor, for: .normal)
        aiKeyButton.titleLabel?.font = .systemFont(ofSize: 10.5, weight: .semibold)
        aiKeyButton.backgroundColor = brandColor.withAlphaComponent(0.10)
        aiKeyButton.layer.cornerRadius = 8
        aiKeyButton.widthAnchor.constraint(equalToConstant: 68).isActive = true
        aiKeyButton.heightAnchor.constraint(equalToConstant: 30).isActive = true
        aiKeyButton.showsMenuAsPrimaryAction = true

        let sceneRow = makeSettingsRow(title: "场景", control: intentButton)
        let lengthRow = makeSettingsRow(title: "长度", control: lengthControl)
        let styleRow = makeSettingsRow(title: "风格", control: styleControl)
        let countRow = makeSettingsRow(title: "候选", control: countControl)
        let personalityRow = makeSettingsRow(title: "她的性格", control: personalityButton)
        let emojiRow = makeEmojiRow()
        let aiRow = makeAIRow()

        let settingsStack = UIStackView(arrangedSubviews: [
            sceneRow, lengthRow, styleRow, countRow, personalityRow, emojiRow, aiRow
        ])
        settingsStack.translatesAutoresizingMaskIntoConstraints = false
        settingsStack.axis = .vertical
        settingsStack.alignment = .fill
        settingsStack.spacing = 5

        settingsView.addSubview(titleLabel)
        settingsView.addSubview(doneButton)
        settingsView.addSubview(settingsStack)

        NSLayoutConstraint.activate([
            settingsView.topAnchor.constraint(equalTo: contentView.topAnchor),
            settingsView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            settingsView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            settingsView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),

            titleLabel.topAnchor.constraint(equalTo: settingsView.topAnchor, constant: 12),
            titleLabel.leadingAnchor.constraint(equalTo: settingsView.leadingAnchor, constant: 14),

            doneButton.trailingAnchor.constraint(equalTo: settingsView.trailingAnchor, constant: -12),
            doneButton.centerYAnchor.constraint(equalTo: titleLabel.centerYAnchor),
            doneButton.widthAnchor.constraint(equalToConstant: 52),
            doneButton.heightAnchor.constraint(equalToConstant: 30),

            settingsStack.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 8),
            settingsStack.leadingAnchor.constraint(equalTo: settingsView.leadingAnchor, constant: 14),
            settingsStack.trailingAnchor.constraint(equalTo: settingsView.trailingAnchor, constant: -14)
        ])

        refreshSettingsControls()
    }

    private func configureAllCandidatesView() {
        allCandidatesView.translatesAutoresizingMaskIntoConstraints = false
        allCandidatesView.backgroundColor = .systemBackground
        allCandidatesView.isHidden = true
        contentView.addSubview(allCandidatesView)

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = "全部候选"
        titleLabel.font = .systemFont(ofSize: 16, weight: .bold)
        titleLabel.textColor = .label

        let closeButton = UIButton(type: .system)
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        closeButton.setTitle("关闭", for: .normal)
        closeButton.setTitleColor(.systemBackground, for: .normal)
        closeButton.titleLabel?.font = .systemFont(ofSize: 12.5, weight: .semibold)
        closeButton.backgroundColor = brandColor
        closeButton.layer.cornerRadius = 9
        closeButton.addTarget(self, action: #selector(allCandidatesCloseTapped), for: .touchUpInside)

        allCandidatesScrollView.translatesAutoresizingMaskIntoConstraints = false
        allCandidatesScrollView.alwaysBounceVertical = true
        allCandidatesScrollView.showsVerticalScrollIndicator = true

        allCandidatesStack.translatesAutoresizingMaskIntoConstraints = false
        allCandidatesStack.axis = .vertical
        allCandidatesStack.alignment = .fill
        allCandidatesStack.spacing = 7

        allCandidatesView.addSubview(titleLabel)
        allCandidatesView.addSubview(closeButton)
        allCandidatesView.addSubview(allCandidatesScrollView)
        allCandidatesScrollView.addSubview(allCandidatesStack)

        NSLayoutConstraint.activate([
            allCandidatesView.topAnchor.constraint(equalTo: contentView.topAnchor),
            allCandidatesView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            allCandidatesView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            allCandidatesView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),

            titleLabel.topAnchor.constraint(equalTo: allCandidatesView.topAnchor, constant: 12),
            titleLabel.leadingAnchor.constraint(equalTo: allCandidatesView.leadingAnchor, constant: 14),

            closeButton.trailingAnchor.constraint(equalTo: allCandidatesView.trailingAnchor, constant: -12),
            closeButton.centerYAnchor.constraint(equalTo: titleLabel.centerYAnchor),
            closeButton.widthAnchor.constraint(equalToConstant: 52),
            closeButton.heightAnchor.constraint(equalToConstant: 30),

            allCandidatesScrollView.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 8),
            allCandidatesScrollView.leadingAnchor.constraint(equalTo: allCandidatesView.leadingAnchor, constant: 14),
            allCandidatesScrollView.trailingAnchor.constraint(equalTo: allCandidatesView.trailingAnchor, constant: -14),
            allCandidatesScrollView.bottomAnchor.constraint(equalTo: contentView.safeAreaLayoutGuide.bottomAnchor, constant: -6),

            allCandidatesStack.topAnchor.constraint(equalTo: allCandidatesScrollView.contentLayoutGuide.topAnchor),
            allCandidatesStack.leadingAnchor.constraint(equalTo: allCandidatesScrollView.contentLayoutGuide.leadingAnchor),
            allCandidatesStack.trailingAnchor.constraint(equalTo: allCandidatesScrollView.contentLayoutGuide.trailingAnchor),
            allCandidatesStack.bottomAnchor.constraint(equalTo: allCandidatesScrollView.contentLayoutGuide.bottomAnchor),
            allCandidatesStack.widthAnchor.constraint(equalTo: allCandidatesScrollView.frameLayoutGuide.widthAnchor)
        ])
    }

    private func showAllCandidates() {
        for view in allCandidatesStack.arrangedSubviews {
            allCandidatesStack.removeArrangedSubview(view)
            view.removeFromSuperview()
        }

        for (index, reply) in replies.enumerated() {
            let row = UIStackView()
            row.axis = .horizontal
            row.alignment = .center
            row.spacing = 8
            row.isLayoutMarginsRelativeArrangement = true
            row.layoutMargins = UIEdgeInsets(top: 8, left: 10, bottom: 8, right: 8)
            row.backgroundColor = .secondarySystemBackground
            row.layer.cornerRadius = 12
            row.layer.cornerCurve = .continuous

            let label = UILabel()
            label.numberOfLines = 0
            label.font = .systemFont(ofSize: 13, weight: .regular)
            label.textColor = .label
            label.text = "【\(reply.tag)】\(reply.text)"
            label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

            let selectButton = UIButton(type: .system)
            selectButton.translatesAutoresizingMaskIntoConstraints = false
            selectButton.setTitle("选", for: .normal)
            selectButton.setTitleColor(brandColor, for: .normal)
            selectButton.titleLabel?.font = .systemFont(ofSize: 12, weight: .semibold)
            selectButton.backgroundColor = brandColor.withAlphaComponent(0.10)
            selectButton.layer.cornerRadius = 9
            selectButton.widthAnchor.constraint(equalToConstant: 38).isActive = true
            selectButton.heightAnchor.constraint(equalToConstant: 32).isActive = true
            selectButton.addAction(UIAction { [weak self] _ in
                self?.selectReplyFromAll(index)
            }, for: .touchUpInside)

            row.addArrangedSubview(label)
            row.addArrangedSubview(selectButton)
            allCandidatesStack.addArrangedSubview(row)
        }

        allCandidatesView.isHidden = false
        allCandidatesScrollView.setContentOffset(.zero, animated: false)
    }

    private func selectReplyFromAll(_ index: Int) {
        guard replies.indices.contains(index) else {
            return
        }
        replyIndex = index
        tripleIndex = 0
        insertResetWorkItem?.cancel()
        copyResetWorkItem?.cancel()
        allCandidatesView.isHidden = true
        feedback.impactOccurred()
        renderCurrentReply()
    }

    @objc private func allCandidatesCloseTapped() {
        allCandidatesView.isHidden = true
    }

    private func makeSettingsRow(title: String, control: UIView) -> UIStackView {
        let label = UILabel()
        label.text = title
        label.font = .systemFont(ofSize: 12.5, weight: .semibold)
        label.textColor = .label
        label.widthAnchor.constraint(equalToConstant: 64).isActive = true

        let row = UIStackView(arrangedSubviews: [label, control])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 8
        return row
    }

    private func makeEmojiRow() -> UIStackView {
        let label = UILabel()
        label.text = "表情"
        label.font = .systemFont(ofSize: 12.5, weight: .semibold)
        label.textColor = .label
        label.widthAnchor.constraint(equalToConstant: 64).isActive = true

        let spacer = UIView()
        spacer.translatesAutoresizingMaskIntoConstraints = false
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [label, spacer, emojiSwitch])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 8
        return row
    }

    private func makeAIRow() -> UIStackView {
        let label = UILabel()
        label.text = "AI 回复"
        label.font = .systemFont(ofSize: 12.5, weight: .semibold)
        label.textColor = .label
        label.widthAnchor.constraint(equalToConstant: 64).isActive = true

        let spacer = UIView()
        spacer.translatesAutoresizingMaskIntoConstraints = false
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [label, spacer, aiSwitch, aiKeyButton])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 6
        return row
    }

    private func styleMenuButton(_ button: UIButton) {
        button.translatesAutoresizingMaskIntoConstraints = false
        button.backgroundColor = .tertiarySystemFill
        button.layer.cornerRadius = 9
        button.setTitleColor(.label, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 12.5, weight: .semibold)
        button.contentHorizontalAlignment = .left
        button.contentEdgeInsets = UIEdgeInsets(top: 0, left: 10, bottom: 0, right: 10)
        button.heightAnchor.constraint(equalToConstant: 32).isActive = true
        button.setContentHuggingPriority(.defaultLow, for: .horizontal)
    }

    private func styleSettingsSegmented(_ control: UISegmentedControl) {
        control.translatesAutoresizingMaskIntoConstraints = false
        control.selectedSegmentTintColor = brandColor
        control.backgroundColor = .tertiarySystemFill
        control.setTitleTextAttributes([
            .font: UIFont.systemFont(ofSize: 11.5, weight: .semibold),
            .foregroundColor: UIColor.systemBackground
        ], for: .selected)
        control.setTitleTextAttributes([
            .font: UIFont.systemFont(ofSize: 11.5, weight: .medium),
            .foregroundColor: UIColor.label
        ], for: .normal)
        control.heightAnchor.constraint(equalToConstant: 32).isActive = true
    }

    private func loadSettings() {
        let defaults = UserDefaults.standard

        let savedIntent = defaults.string(forKey: intentDefaultsKey) ?? "auto"
        settingsIntent = intentOptions.contains(where: { $0.key == savedIntent }) ? savedIntent : "auto"

        let savedLength = defaults.string(forKey: lengthDefaultsKey) ?? "normal"
        settingsLength = lengthKeys.contains(savedLength) ? savedLength : "normal"

        let savedStyle = defaults.string(forKey: styleDefaultsKey) ?? "natural"
        settingsStyle = styleKeys.contains(savedStyle) ? savedStyle : "natural"

        let savedPersonality = defaults.string(forKey: personalityDefaultsKey) ?? "default"
        settingsPersonality = personalityOptions.contains(where: { $0.key == savedPersonality }) ? savedPersonality : "default"

        settingsCount = defaults.integer(forKey: countDefaultsKey) == 3 ? 3 : 6
        settingsEmoji = defaults.bool(forKey: emojiDefaultsKey)
        aiEnabled = defaults.object(forKey: aiEnabledDefaultsKey) as? Bool ?? true
        aiKey = defaults.string(forKey: aiKeyDefaultsKey) ?? ""
        deepSeekKey = defaults.string(forKey: deepSeekKeyDefaultsKey) ?? ""
        if let savedPane = defaults.string(forKey: keyboardPaneDefaultsKey),
           let pane = KeyboardPane(rawValue: Int(savedPane) ?? -1) {
            keyboardPane = pane
        } else if let wasTyping = defaults.object(forKey: typingModeDefaultsKey) as? Bool {
            keyboardPane = wasTyping ? .typing : .reply
        } else {
            keyboardPane = .typing
        }
        if let savedLayout = defaults.object(forKey: typingLayoutDefaultsKey) as? Int,
           let mode = TypingMode(rawValue: savedLayout) {
            typingLayoutMode = mode
        } else {
            typingLayoutMode = .pinyin9
        }
        let savedHeight = defaults.double(forKey: keyboardHeightDefaultsKey)
        keyboardHeight = savedHeight > 0 ? min(480, max(330, CGFloat(savedHeight))) : 366
        keyboardSkin = KeyboardSkin.skin(for: defaults.string(forKey: keyboardSkinDefaultsKey) ?? KeyboardSkin.mono.key)
        recentReplies = defaults.stringArray(forKey: recentDefaultsKey) ?? []
    }

    private func refreshSettingsControls() {
        if let index = lengthKeys.firstIndex(of: settingsLength) {
            lengthControl.selectedSegmentIndex = index
        }
        if let index = styleKeys.firstIndex(of: settingsStyle) {
            styleControl.selectedSegmentIndex = index
        }
        countControl.selectedSegmentIndex = settingsCount == 3 ? 0 : 1
        emojiSwitch.isOn = settingsEmoji
        aiSwitch.isOn = aiEnabled
        rebuildAIKeyMenu()
        rebuildIntentMenu()
        rebuildPersonalityMenu()
    }

    private func optionLabel(_ key: String, options: [SettingOption]) -> String {
        options.first(where: { $0.key == key })?.label ?? options[0].label
    }

    private func rebuildIntentMenu() {
        intentButton.setTitle(optionLabel(settingsIntent, options: intentOptions), for: .normal)
        let actions = intentOptions.map { option in
            UIAction(title: option.label, state: option.key == settingsIntent ? .on : .off) { [weak self] _ in
                guard let self = self else { return }
                self.settingsIntent = option.key
                UserDefaults.standard.set(option.key, forKey: self.intentDefaultsKey)
                self.rebuildIntentMenu()
            }
        }
        intentButton.menu = UIMenu(title: "场景", children: actions)
        intentButton.showsMenuAsPrimaryAction = true
    }

    private func rebuildPersonalityMenu() {
        personalityButton.setTitle(optionLabel(settingsPersonality, options: personalityOptions), for: .normal)
        let actions = personalityOptions.map { option in
            UIAction(title: option.label, state: option.key == settingsPersonality ? .on : .off) { [weak self] _ in
                guard let self = self else { return }
                self.settingsPersonality = option.key
                UserDefaults.standard.set(option.key, forKey: self.personalityDefaultsKey)
                self.rebuildPersonalityMenu()
            }
        }
        personalityButton.menu = UIMenu(title: "她的性格", children: actions)
        personalityButton.showsMenuAsPrimaryAction = true
    }

    private func updateGlobeVisibility() {
        globeButton.isHidden = !needsInputModeSwitchKey
    }

    private func keyboardPaneChanged() {
        guard
            let newPane = KeyboardPane(rawValue: typingModeControl.selectedSegmentIndex),
            newPane != keyboardPane
        else {
            return
        }
        if keyboardPane == .typing {
            commitPinyinCompositionIfNeeded()
        }
        keyboardPane = newPane
        UserDefaults.standard.set(String(newPane.rawValue), forKey: keyboardPaneDefaultsKey)
        updateKeyboardPane()
        feedback.impactOccurred()
    }

    private func updateKeyboardPane() {
        typingModeControl.selectedSegmentIndex = keyboardPane.rawValue
        typingView.isHidden = keyboardPane != .typing
        boardView.isHidden = keyboardPane == .typing
        inputModeButton.isHidden = keyboardPane != .typing
        if keyboardPane != .typing {
            inputModePanelView.isHidden = true
            candidatePanelView.isHidden = true
        }

        readButton.isHidden = true
        sourceLabel.isHidden = true
        modeControl.isHidden = true
        cardView.isHidden = true
        bottomStack.isHidden = true
        inputControlsStack.isHidden = true

        switch keyboardPane {
        case .typing:
            syncPinyinMode()
        case .reply, .polish:
            if lastPinyinState != nil {
                _ = pinyinBridge.reset()
            }
            lastPinyinState = nil
            typingView.clearCandidates()
            let context: ReplyBoardContext = keyboardPane == .polish ? .polish : .reply
            var didResetBoard = false
            if boardRequestContext != context {
                boardRequestContext = context
                boardView.setContext(context)
                sourceText = ""
                replies = []
                cancelAIRequest()
                loadingIndicator.stopAnimating()
                boardStyleKey = "gaoqing"
                lastInsertedBoardReply = nil
                didResetBoard = true
            }
            if didResetBoard, keyboardPane == .polish {
                let before = textDocumentProxy.documentContextBeforeInput ?? ""
                let selected = textDocumentProxy.selectedText ?? ""
                let draft = (before + selected).trimmingCharacters(in: .whitespacesAndNewlines)
                if !draft.isEmpty {
                    sourceText = String(draft.prefix(1000))
                    boardView.setSource(sourceText)
                }
            }
            boardView.setSource(sourceText)
            boardView.setSelectedStyleKey(boardStyleKey)
        }
    }

    private func inputModePanelTapped() {
        candidatePanelView.isHidden = true
        inputModePanelView.present(
            mode: typingView.mode,
            height: keyboardHeight,
            skinKey: keyboardSkin.key
        )
        inputModePanelView.isHidden = false
        feedback.impactOccurred()
    }

    private func hideInputModePanel() {
        inputModePanelView.isHidden = true
    }

    private func presentCandidatePanel(resetPage: Bool) {
        guard let state = lastPinyinState, !state.allCandidates.isEmpty else {
            return
        }
        candidatePanelView.present(
            display: state.display,
            candidates: state.allCandidates,
            syllables: state.syllables,
            activeSyllable: state.activeSyllable,
            skin: keyboardSkin,
            resetPage: resetPage
        )
        candidatePanelView.isHidden = false
    }

    private func hideCandidatePanel() {
        candidatePanelView.isHidden = true
    }

    private func setKeyboardHeight(_ height: CGFloat) {
        applyKeyboardHeight(height.rounded(), persist: true)
    }

    private func applyKeyboardHeight(_ height: CGFloat, persist: Bool) {
        let clamped = min(480, max(330, height))
        keyboardHeight = clamped
        contentHeightConstraint?.constant = clamped
        if persist {
            UserDefaults.standard.set(Double(clamped), forKey: keyboardHeightDefaultsKey)
        }
        view.setNeedsLayout()
        view.layoutIfNeeded()
    }

    @objc private func handleResizePan(_ gesture: UIPanGestureRecognizer) {
        switch gesture.state {
        case .began:
            resizeStartHeight = keyboardHeight
            feedback.impactOccurred()
        case .changed:
            let translation = gesture.translation(in: contentView).y
            applyKeyboardHeight(resizeStartHeight - translation, persist: false)
        case .ended, .cancelled, .failed:
            UserDefaults.standard.set(Double(keyboardHeight), forKey: keyboardHeightDefaultsKey)
        default:
            break
        }
    }

    private var boardContextForCurrentPane: ReplyBoardContext? {
        switch keyboardPane {
        case .reply: return .reply
        case .polish: return .polish
        case .typing: return nil
        }
    }

    private var currentBoardStyle: ReplyBoardStyle {
        ReplyBoardStyle.all.first(where: { $0.key == boardStyleKey }) ?? ReplyBoardStyle.all[0]
    }

    @discardableResult
    private func loadBoardSourceFromClipboard(showError: Bool = true) -> Bool {
        guard
            let raw = UIPasteboard.general.string?.trimmingCharacters(in: .whitespacesAndNewlines),
            !raw.isEmpty
        else {
            if showError {
                boardView.showToast("没读到文字。请先复制对方的话，再点这里粘贴。")
            }
            return false
        }
        cancelAIRequest()
        sourceText = String(raw.prefix(1000))
        replies = []
        aiFailureDiagnostic = nil
        lastInsertedBoardReply = nil
        batchPage = 0
        replyIndex = 0
        tripleIndex = 0
        boardView.setSource(sourceText)
        boardView.showStyles(keepSource: true)
        boardView.setSelectedStyleKey(boardStyleKey)
        feedback.impactOccurred()
        return true
    }

    private func clearBoard() {
        cancelAIRequest()
        loadingIndicator.stopAnimating()
        removeLastInsertedBoardReplyIfPresent()
        sourceText = ""
        replies = []
        aiFailureDiagnostic = nil
        lastInsertedBoardReply = nil
        boardStyleKey = "gaoqing"
        boardView.setSource("")
        boardView.setSelectedStyleKey(nil)
        boardView.showStyles(keepSource: false)
        boardView.showToast("已清空")
    }

    private func recognizeClipboardScreenshotForBoard() {
        guard let image = UIPasteboard.general.image else {
            boardView.showToast("剪贴板里没有截图，先把聊天截图复制下来")
            return
        }
        boardView.showToast("正在识别截图…")
        ScreenshotOCR.extractLatestIncomingMessage(from: image) { [weak self] result in
            guard let self = self else { return }
            switch result {
            case .success(let text):
                let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else {
                    self.boardView.showToast("截图里没认出文字")
                    return
                }
                self.cancelAIRequest()
                self.sourceText = String(trimmed.prefix(1000))
                self.replies = []
                self.aiFailureDiagnostic = nil
                self.lastInsertedBoardReply = nil
                self.batchPage = 0
                self.replyIndex = 0
                self.tripleIndex = 0
                self.boardView.setSource(self.sourceText)
                self.boardView.showStyles(keepSource: true)
                self.boardView.setSelectedStyleKey(self.boardStyleKey)
                self.boardView.showToast("已识别截图，选个风格生成")
            case .failure(let error):
                self.boardView.showToast(error.localizedDescription)
            }
        }
    }

    private func removeLastInsertedBoardReplyIfPresent() {
        guard
            let last = lastInsertedBoardReply,
            !last.isEmpty,
            let before = textDocumentProxy.documentContextBeforeInput,
            before.hasSuffix(last)
        else {
            return
        }
        for _ in last {
            textDocumentProxy.deleteBackward()
        }
        lastInsertedBoardReply = nil
    }

    private func insertBoardReply(at index: Int) {
        guard replies.indices.contains(index) else {
            return
        }
        let text = replies[index].text
        removeLastInsertedBoardReplyIfPresent()
        textDocumentProxy.insertText(text)
        lastInsertedBoardReply = text
        rememberUsed(text)
        boardView.setSelectedReplyIndex(index)
        feedback.impactOccurred()
    }

    private func syncPinyinMode() {
        guard typingView.mode == .pinyin26 || typingView.mode == .pinyin9 else {
            lastPinyinState = nil
            typingView.clearCandidates()
            return
        }
        guard pinyinBridge.isAvailable else {
            showPinyinUnavailable()
            return
        }
        let engineMode = typingView.mode == .pinyin9 ? "t9" : "pinyin"
        if let state = pinyinBridge.setMode(engineMode) {
            pinyinBridge.setContext(textDocumentProxy.documentContextBeforeInput ?? "")
            applyPinyinState(state)
        } else {
            showPinyinUnavailable()
        }
    }

    private func showPinyinUnavailable() {
        lastPinyinState = nil
        typingView.updateCandidates(preedit: "拼音不可用", candidates: [], page: 0, pageCount: 1)
    }

    private func applyPinyinState(_ state: PinyinState) {
        lastPinyinState = state
        let hasMore = !state.allCandidates.isEmpty && (state.allCandidates.count > 5 || !state.syllables.isEmpty)
        typingView.updateCandidates(
            preedit: state.display,
            candidates: state.candidates,
            page: state.page,
            pageCount: state.pageCount,
            moreAvailable: hasMore
        )
    }

    private func handlePinyinAction(_ action: PinyinActionResult) {
        if action.result.type == "commit", let text = action.result.text, !text.isEmpty {
            textDocumentProxy.insertText(text)
            pinyinBridge.committed(text)
            feedback.impactOccurred()
        }
        if lastPinyinState != nil || action.result.type == "commit" {
            pinyinBridge.setContext(textDocumentProxy.documentContextBeforeInput ?? "")
        }
        applyPinyinState(action.state)
    }

    private func commitPinyinCompositionIfNeeded() {
        guard let state = lastPinyinState, !state.preedit.isEmpty, pinyinBridge.isAvailable else {
            return
        }
        if let action = pinyinBridge.key("space") {
            handlePinyinAction(action)
        }
    }

    private func insertTypedText(_ text: String) {
        textDocumentProxy.insertText(text)
        if lastPinyinState != nil {
            pinyinBridge.setContext(textDocumentProxy.documentContextBeforeInput ?? "")
        }
        feedback.impactOccurred()
    }

    private func currentMessages() -> [String] {
        guard replies.indices.contains(replyIndex) else {
            return []
        }
        return replies[replyIndex].displayMessages
    }

    private func updateActionButtons() {
        let hasReplies = !replies.isEmpty
        let messages = currentMessages()
        let isTriple = settingsLength == "triple" && messages.count > 1

        previousButton.isEnabled = hasReplies && replies.count > 1
        nextButton.isEnabled = hasReplies && replies.count > 1
        againButton.isEnabled = hasReplies
        insertButton.isEnabled = hasReplies
        insertButton.alpha = hasReplies ? 1.0 : 0.45
        copyButton.isHidden = !hasReplies || isTriple
        allButton.isHidden = !hasReplies || settingsCount != 6

        if hasReplies {
            if isTriple {
                if tripleIndex >= messages.count {
                    insertButton.setTitle("已填完\(messages.count)条", for: .normal)
                    insertButton.isEnabled = false
                    insertButton.alpha = 0.55
                } else {
                    let safeIndex = min(max(tripleIndex, 0), messages.count - 1)
                    insertButton.setTitle("填入第\(safeIndex + 1)条", for: .normal)
                }
            } else {
                insertButton.setTitle("填入输入框", for: .normal)
            }
        } else {
            insertButton.setTitle("填入输入框", for: .normal)
        }
    }

    private func styledText(_ text: String, fontSize: CGFloat = 15) -> NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = 2.5
        paragraph.lineBreakMode = .byTruncatingTail
        return NSAttributedString(string: text, attributes: [
            .font: UIFont.systemFont(ofSize: fontSize, weight: .regular),
            .foregroundColor: UIColor.label,
            .paragraphStyle: paragraph
        ])
    }

    private func showMessage(_ message: String, title: String) {
        cancelAIRequest()
        loadingIndicator.stopAnimating()
        aiFailureDiagnostic = nil
        insertResetWorkItem?.cancel()
        copyResetWorkItem?.cancel()
        replies = []
        replyIndex = 0
        tripleIndex = 0
        allCandidatesView.isHidden = true
        analysisLabel.text = title
        replyLabel.attributedText = styledText(message)
        pageLabel.text = "0/0"
        updateActionButtons()
        if keyboardPane != .typing {
            boardView.showToast(message)
            boardView.showStyles(keepSource: true)
        }
    }

    private func currentModeKey() -> String {
        let index = min(max(modeControl.selectedSegmentIndex, 0), modeKeys.count - 1)
        return modeKeys[index]
    }

    private func currentOptions() -> [String: Any] {
        var options: [String: Any] = [
            "intent": settingsIntent,
            "length": settingsLength,
            "style": settingsStyle,
            "personality": settingsPersonality,
            "emoji": settingsEmoji,
            "count": settingsCount
        ]
        if !recentReplies.isEmpty {
            options["avoid"] = recentReplies
        }
        return options
    }

    private func rememberUsed(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return
        }
        recentReplies.removeAll(where: { $0 == trimmed })
        recentReplies.insert(trimmed, at: 0)
        if recentReplies.count > 20 {
            recentReplies = Array(recentReplies.prefix(20))
        }
        UserDefaults.standard.set(recentReplies, forKey: recentDefaultsKey)
    }

    private func resetReplyPosition() {
        batchPage = 0
        replyIndex = 0
        tripleIndex = 0
        insertResetWorkItem?.cancel()
        copyResetWorkItem?.cancel()
    }

    private func generateReplies(extraAvoid: [String] = []) {
        guard !sourceText.isEmpty else {
            if keyboardPane != .typing {
                boardView.showToast("先粘贴或截图识别对方的话")
            }
            return
        }
        aiFailureDiagnostic = nil
        cancelAIRequest()
        if keyboardPane != .typing {
            boardRequestContext = keyboardPane == .polish ? .polish : .reply
            boardView.setSource(sourceText)
            boardView.showLoading(source: sourceText, style: currentBoardStyle)
        }
        if aiEnabled {
            generateWithAI(extraAvoid: extraAvoid)
            return
        }
        generateLocalReplies()
    }

    private func generateLocalReplies(note: String? = nil) {
        loadingIndicator.stopAnimating()
        if keyboardPane == .polish {
            generateLocalPolishReplies(note: note)
            return
        }
        guard engine.isAvailable else {
            showMessage("本地回复库没有加载成功，请重新安装一次。", title: "生成失败")
            return
        }
        guard let payload = engine.generate(
            message: sourceText,
            mode: currentModeKey(),
            page: batchPage,
            options: currentOptions()
        ), payload.ok, !payload.replies.isEmpty else {
            showMessage("这次没有生成成功，请重新读取一次。", title: "生成失败")
            return
        }

        replies = payload.replies
        replyIndex = 0
        tripleIndex = 0
        insertResetWorkItem?.cancel()
        copyResetWorkItem?.cancel()
        if let note = note {
            analysisLabel.text = note + " · " + payload.analysis
        } else {
            analysisLabel.text = payload.analysis
        }
        renderCurrentReply()
        renderBoardResultsIfNeeded()
    }

    private func generateLocalPolishReplies(note: String? = nil) {
        let text = sourceText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            return
        }
        let variants = [
            "我想认真跟你说：\(text)",
            "其实我一直想说：\(text)",
            "有句话想跟你说：\(text)",
            "我直说吧：\(text)",
            "想让你知道：\(text)",
            "和你说个心里话：\(text)"
        ]
        replies = variants.map { variant in
            ReplyOption(tag: "本地", text: variant, messages: [variant])
        }
        replyIndex = 0
        tripleIndex = 0
        insertResetWorkItem?.cancel()
        copyResetWorkItem?.cancel()
        analysisLabel.text = note ?? "本地通用润色"
        renderCurrentReply()
        renderBoardResultsIfNeeded()
    }

    private func renderBoardResultsIfNeeded() {
        boardView.setSource(sourceText)
        boardView.showResults(
            source: sourceText,
            style: currentBoardStyle,
            replies: replies,
            diagnostic: aiFailureDiagnostic
        )
    }

    private func cancelAIRequest() {
        aiRequestID = UUID()
        aiRequestTask?.cancel()
        aiRequestTask = nil
    }

    private func generateWithAI(extraAvoid: [String]) {
        guard !sourceText.isEmpty else {
            return
        }
        cancelAIRequest()
        aiFailures = []
        aiFailureDiagnostic = nil
        let requestID = UUID()
        aiRequestID = requestID

        replies = []
        replyIndex = 0
        tripleIndex = 0
        allCandidatesView.isHidden = true
        insertResetWorkItem?.cancel()
        copyResetWorkItem?.cancel()
        analysisLabel.text = "AI · 正在读她的话…"
        replyLabel.attributedText = styledText("AI 正在看她发的这句话，稍等几秒…")
        pageLabel.text = "0/0"
        updateActionButtons()
        loadingIndicator.startAnimating()

        var providers: [AIProvider] = []
        if !deepSeekKey.isEmpty, let url = URL(string: "https://api.deepseek.com/chat/completions") {
            providers.append(AIProvider(
                name: "DeepSeek",
                url: url,
                model: "deepseek-flash",
                authorization: "Bearer \(deepSeekKey)",
                extraHeaders: [:],
                extraBody: [
                    "response_format": ["type": "json_object"],
                    "thinking": ["type": "disabled"]
                ]
            ))
        }
        if !aiKey.isEmpty, let url = URL(string: "https://open.bigmodel.cn/api/paas/v4/chat/completions") {
            providers.append(AIProvider(
                name: "智谱 GLM-4.7-Flash",
                url: url,
                model: "glm-4.7-flash",
                authorization: "Bearer \(aiKey)",
                extraHeaders: [:],
                extraBody: ["thinking": ["type": "disabled"]]
            ))
            providers.append(AIProvider(
                name: "智谱 GLM-4.6V-Flash",
                url: url,
                model: "glm-4.6v-flash",
                authorization: "Bearer \(aiKey)",
                extraHeaders: [:],
                extraBody: [:]
            ))
        }
        if let url = URL(string: "https://text.pollinations.ai/openai") {
            providers.append(AIProvider(
                name: "Pollinations",
                url: url,
                model: "openai-fast",
                authorization: nil,
                extraHeaders: [
                    "Referer": "https://heart-keyboard.local/",
                    "User-Agent": "HeartKeyboard/1.0"
                ],
                extraBody: [:]
            ))
        }

        guard !providers.isEmpty else {
            finishAIFailure()
            return
        }

        sendAIRequest(
            providers: providers,
            index: 0,
            messages: buildAIMessages(extraAvoid: extraAvoid),
            requestID: requestID
        )
    }

    private func sendAIRequest(
        providers: [AIProvider],
        index: Int,
        messages: [[String: String]],
        requestID: UUID
    ) {
        guard index < providers.count else {
            finishAIFailure()
            return
        }

        let provider = providers[index]
        var body: [String: Any] = [
            "model": provider.model,
            "messages": messages,
            "temperature": 0.9,
            "max_tokens": 1800,
            "stream": false
        ]
        for (key, value) in provider.extraBody {
            body[key] = value
        }
        var request = URLRequest(url: provider.url)
        request.httpMethod = "POST"
        request.timeoutInterval = 35
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let authorization = provider.authorization {
            request.setValue(authorization, forHTTPHeaderField: "Authorization")
        }
        for (key, value) in provider.extraHeaders {
            request.setValue(value, forHTTPHeaderField: key)
        }
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        let task = URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            DispatchQueue.main.async {
                guard let self = self, self.aiRequestID == requestID else {
                    return
                }
                if let error = error {
                    self.recordAIFailure(provider, error: error)
                    self.sendAIRequest(
                        providers: providers,
                        index: index + 1,
                        messages: messages,
                        requestID: requestID
                    )
                    return
                }
                guard
                    let data = data,
                    let http = response as? HTTPURLResponse,
                    (200..<300).contains(http.statusCode)
                else {
                    self.recordAIFailure(
                        provider,
                        status: (response as? HTTPURLResponse)?.statusCode,
                        data: data
                    )
                    self.sendAIRequest(
                        providers: providers,
                        index: index + 1,
                        messages: messages,
                        requestID: requestID
                    )
                    return
                }
                do {
                    let result = try self.parseAIResponse(data, provider: provider.name)
                    self.applyAIResult(result)
                } catch {
                    self.recordAIFailure(provider, parseFailure: true)
                    self.sendAIRequest(
                        providers: providers,
                        index: index + 1,
                        messages: messages,
                        requestID: requestID
                    )
                }
            }
        }
        aiRequestTask = task
        task.resume()
    }

    private func recordAIFailure(
        _ provider: AIProvider,
        status: Int? = nil,
        data: Data? = nil,
        error: Error? = nil,
        parseFailure: Bool = false
    ) {
        let shortName: String
        if provider.name == "DeepSeek" {
            shortName = "DeepSeek"
        } else if provider.name.contains("4.6") {
            shortName = "智谱4.6V"
        } else if provider.name.contains("4.7") {
            shortName = "智谱4.7"
        } else if provider.name == "Pollinations" {
            shortName = "备用"
        } else {
            shortName = provider.name
        }

        var reason = "网络"
        if error == nil {
            if parseFailure {
                reason = "格式"
            } else if let status = status {
                reason = "\(status)"
                if
                    let data = data,
                    let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
                    let errorObject = object["error"] as? [String: Any]
                {
                    if let code = errorObject["code"] as? String, !code.isEmpty {
                        reason = code == "FREE_LIMIT" ? "限流" : code
                    } else if let code = errorObject["code"] as? Int {
                        reason = "\(code)"
                    }
                }
            } else {
                reason = "错误"
            }
        }
        aiFailures.append("\(shortName)=\(reason)")
    }

    private func finishAIFailure() {
        if aiKey.isEmpty {
            aiFailures.insert("未设置Key", at: 0)
        }
        aiFailureDiagnostic = aiFailures.isEmpty ? "未知原因" : aiFailures.joined(separator: "；")
        generateLocalReplies()
        analysisLabel.text = "AI 失败，先用本地"
        renderBoardResultsIfNeeded()
    }

    private var humanToneRules: String {
        """
        真人感要求（很重要）：
        你写的是用户要直接发到微信里的话，不是助手回答。像用户本人在随手回消息，不像AI、客服、心理咨询师、情感博主或作文。
        - 先接对方这句话里具体的人和事，只说针对这句话的反应；不要放哪都能用的万能安慰。
        - 用日常口语，短一点，可以省略主谓宾，可以有停顿和一点小情绪。不要每句都完整工整，不要排比、对仗、成语堆砌、金句升华，也不要最后上升成人生道理。
        - 不要用心理咨询/客服/情感博主套话，比如“听起来你真的很…”“我能理解你的感受”“你已经很棒了”“这不是你的错”“记得好好爱自己”；不要反复说“情绪价值/边界感/内核/治愈/原生家庭/课题分离”。
        - 不要用“不是…而是…”“与其…不如…”“既…又…”这类工整对比句。
        - 不要每条都从“其实/我懂/我在/别难过/是啊”开头；不要每条都先共情、再建议、最后抛问题。每条开头和角度要不一样。
        - 不要每条都以问句收尾，不要主动给建议或硬推进关系；有时候陈述一句就够了。
        - 可以有一点自己的小情绪和小反应，但别刻薄、别PUA、别卑微。关系不明确时不要越界亲密，不要随便叫“宝宝/宝贝/乖”。
        - 不要动不动就“抱抱/摸摸头/心疼你/乖”，除非关系或风格明确在哄或甜言蜜语；能说具体的事就别只说空泛安慰。
        - 语气词和标点克制：别连用“呢/啦/呀/哦/嘛/～”，别满屏“！/……”，不要颜文字。除非风格明确要求（古风、中二、相声等），不要突然文艺或书面化。
        - 表情只在允许时使用，最多1个。不要在回复里加“回复：”“示例：”“版本一”等前缀，也不要在一条消息里换行。
        - 不编造对方没说过的事、共同回忆、承诺、具体时间地点；不确定就只回应表面或问一句具体的。对方说“行/好/可以”就是同意，顺着落实，别追问为什么。
        """
    }

    private var humanLengthRule: String {
        switch settingsLength {
        case "short":
            return "长度：短句，一条，尽量不超过25个字，不要写成段落。"
        case "triple":
            return "长度：三连发，拆成2-3条微信短消息，每条约6-20个字，长短错落，不要三条一样长；text 是这些消息的拼接。"
        default:
            return "长度：标准，1-2句，尽量不超过50个字，不要小作文。"
        }
    }

    private func buildAIMessages(extraAvoid: [String]) -> [[String: String]] {
        if keyboardPane == .polish {
            return buildBoardPolishAIMessages(extraAvoid: extraAvoid)
        }
        if keyboardPane != .typing {
            return buildBoardReplyAIMessages(extraAvoid: extraAvoid)
        }

        let modeIndex = min(max(modeControl.selectedSegmentIndex, 0), modeLabels.count - 1)
        let modeLabel = modeLabels[modeIndex]
        let modeNote: String
        switch currentModeKey() {
        case "love":
            modeNote = "恋爱中：可以亲密、直接、有安全感。"
        case "friend":
            modeNote = "朋友：自然、有支持感，不要暧昧越界。"
        case "soothe":
            modeNote = "哄人/冲突：先顺着她的情绪接一句具体的，认错或安慰，不急着讲道理。"
        default:
            modeNote = "暧昧期：留有余地，可以轻微试探，不要过度亲密。"
        }

        let styleLabel = styleLabels[min(max(styleKeys.firstIndex(of: settingsStyle) ?? 1, 0), styleLabels.count - 1)]
        let styleNote: String
        switch settingsStyle {
        case "restrained":
            styleNote = "克制：句子短，少感叹号，不油腻。"
        case "direct":
            styleNote = "直球：表达明确，少绕弯，不油腻。"
        default:
            styleNote = "自然：像平时聊天，不端着。"
        }

        let personalityLabel = optionLabel(settingsPersonality, options: personalityOptions)
        let personalityNote: String
        switch settingsPersonality {
        case "sensitive":
            personalityNote = "敏感细腻：语气柔软，少催促，不用命令句。"
        case "slow":
            personalityNote = "理性慢热：尊重节奏，不逼她立刻回应。"
        case "lively":
            personalityNote = "活泼直率：可以俏皮一点，但也别贫嘴。"
        case "direct":
            personalityNote = "直来直往：直接说清楚，少兜圈子。"
        case "independent":
            personalityNote = "独立有主见：不要用“乖”“听话”这类哄小孩的说法，不要替她做决定。"
        case "clingy":
            personalityNote = "爱撒娇：可以更黏、更宠一点，但要有分寸。"
        case "tough":
            personalityNote = "嘴硬心软：顺着她的反话，耐心哄，不拆穿。"
        default:
            personalityNote = "自然点，别端着，按你俩平时的关系说话。"
        }

        let lengthIndex = min(max(lengthKeys.firstIndex(of: settingsLength) ?? 1, 0), lengthLabels.count - 1)
        let lengthLabel = lengthLabels[lengthIndex]
        let emojiNote = settingsEmoji ? "可以使用少量表情（最多 1 个）" : "不要使用表情符号"
        let intentLabel = settingsIntent == "auto"
            ? "自动判断她的意图"
            : optionLabel(settingsIntent, options: intentOptions)
        let intentNote = settingsIntent == "simp"
            ? "：特别会夸她、拍马屁、说彩虹屁，嘴甜热情，但不能低俗、油腻或贬低自己。"
            : ""

        var seen = Set<String>()
        let avoid = (extraAvoid + recentReplies).filter { text in
            !text.isEmpty && seen.insert(text).inserted
        }.prefix(20)
        let avoidText = avoid.isEmpty ? "无" : avoid.joined(separator: "\n")

        let system = """
        你是“只愿”的聊天代笔，帮用户回复对方刚发来的话；像用户本人在微信里随手回消息，不是助手回答。
        \(humanToneRules)
        \(humanLengthRule)
        你必须真正理解她这句话的具体意思，先回应她说的具体内容；不能输出万能模板，不能只回“我在/我懂/慢慢说”。
        不要油腻、不说教、不卑微、不编造用户没说过的事实；可以适度推进关系，但不能冒犯。
        如果她问“结婚了吗”“多大了”“有对象吗”这类个人信息或试探感情的问题，必须按字面真实回答，再自然接话，不能装傻或答非所问。
        如果她只是说“行/好/可以”，理解为她在答应或确认，回复要顺着落实约定，不要追问她为什么答应。
        如果场景是“舔狗”/彩虹屁，要明显更会夸她、顺着她，但保持体面，不要低俗、油腻或卑微。
        回复里不要复述她的原话，不要加序号，不要写“回复：”之类的前缀。
        输出必须是严格合法的 JSON，不要 markdown，不要解释。格式：
        {"analysis":"一句很短的分析","replies":[{"tag":"接住","text":"完整回复","messages":["要发送的文本"]}]}
        规则：
        - 必须返回 \(settingsCount) 条候选，每条角度不同。
        - 每条 tag 用 2-4 个字，不要六条都用同一个 tag。
        - 如果 length 是“三连发”，每条候选的 messages 返回 2-3 条短消息，text 为这些消息的拼接；其他长度 messages 只有一条。
        - 不要重复 avoid 中的句子。
        """

        let user = """
        关系阶段：\(modeLabel)。\(modeNote)
        场景：\(intentLabel)\(intentNote)
        长度：\(lengthLabel)
        风格：\(styleLabel)。\(styleNote)
        她的性格：\(personalityLabel)。\(personalityNote)
        表情：\(emojiNote)
        候选数量：\(settingsCount)
        她说：\(sourceText)
        最近已经用过、不要重复的回复：
        \(avoidText)
        只写可以直接发出去的真人话，不要AI腔、不要解释。
        """

        return [
            ["role": "system", "content": system],
            ["role": "user", "content": user]
        ]
    }

    private func boardAvoidText(_ extraAvoid: [String]) -> String {
        var seen = Set<String>()
        let avoid = (extraAvoid + recentReplies).filter { text in
            !text.isEmpty && seen.insert(text).inserted
        }.prefix(20)
        return avoid.isEmpty ? "无" : avoid.joined(separator: "\n")
    }

    private func boardModeNote() -> String {
        switch currentModeKey() {
        case "love": return "恋爱中：可以亲密、直接、有安全感。"
        case "friend": return "朋友：自然、有支持感，不要暧昧越界。"
        case "soothe": return "哄人/冲突：先顺着她的情绪接一句具体的，认错或安慰，不急着讲道理。"
        default: return "暧昧期：留有余地，可以轻微试探，不要过度亲密。"
        }
    }

    private func boardLengthLabel() -> String {
        let index = min(max(lengthKeys.firstIndex(of: settingsLength) ?? 1, 0), lengthLabels.count - 1)
        return lengthLabels[index]
    }

    private func boardPersonalityText() -> String {
        let label = optionLabel(settingsPersonality, options: personalityOptions)
        let note: String
        switch settingsPersonality {
        case "sensitive": note = "敏感细腻：语气柔软，少催促，不用命令句。"
        case "slow": note = "理性慢热：尊重节奏，不逼她立刻回应。"
        case "lively": note = "活泼直率：可以俏皮一点，但也别贫嘴。"
        case "direct": note = "直来直往：直接说清楚，少兜圈子。"
        case "independent": note = "独立有主见：不要用“乖”“听话”这类哄小孩的说法，不要替她做决定。"
        case "clingy": note = "爱撒娇：可以更黏、更宠一点，但要有分寸。"
        case "tough": note = "嘴硬心软：顺着她的反话，耐心哄，不拆穿。"
        default: note = "自然点，别端着，按你俩平时的关系说话。"
        }
        return "\(label)。\(note)"
    }

    private func buildBoardReplyAIMessages(extraAvoid: [String]) -> [[String: String]] {
        let style = currentBoardStyle
        let styleText = "\(style.title)。\(style.prompt)"
        let emojiNote = settingsEmoji ? "可以使用少量表情（最多 1 个）" : "不要使用表情符号"
        let avoidText = boardAvoidText(extraAvoid)
        let system = """
        你是“只愿”的聊天代笔。用户会把对方刚发来的话交给你，你写几条可以直接发到微信里的回复。
        当前风格必须让人看得出来，但不能为了风格变成AI表演；再怎么样也要像真人说话。
        \(humanToneRules)
        \(humanLengthRule)
        - 每条都必须真正回应对方刚说的具体内容；不要只有泛泛的安慰，也不要输出万能模板。
        - 每条候选角度不同，不要都先安慰、都道歉、都夸、都反问。
        - 不重复“最近已经用过”的句子。
        - 如果对方问个人信息或试探感情，必须按字面真实回答，不装傻。
        - 不低俗、不侮辱、不歧视、不违法。
        - 必须返回 \(settingsCount) 条候选；每条 tag 用 2-4 个字，不要都用一个 tag。
        - 短句和标准：messages 只有一条，text 与 messages[0] 相同；三连发：messages 返回 2-3 条，text 为拼接。不要把多条挤进一条。
        - 只输出严格合法的 JSON，不要 markdown、解释或分析。格式：
        {"replies":[{"tag":"角度","text":"要发的完整内容","messages":["要发的文本"]}]}
        """

        let user = """
        关系阶段：\(modeLabels[min(max(modeControl.selectedSegmentIndex, 0), modeLabels.count - 1)])。\(boardModeNote())
        回复风格：\(styleText)
        长度：\(boardLengthLabel())
        她的性格：\(boardPersonalityText())
        表情：\(emojiNote)
        候选数量：\(settingsCount)
        她说：\(sourceText)
        最近已经用过、不要重复的回复：
        \(avoidText)
        只写可以直接发出去的真人话，不要AI腔、不要解释。
        """

        return [
            ["role": "system", "content": system],
            ["role": "user", "content": user]
        ]
    }

    private func buildBoardPolishAIMessages(extraAvoid: [String]) -> [[String: String]] {
        let style = currentBoardStyle
        let styleText = "\(style.title)。\(style.prompt)"
        let emojiNote = settingsEmoji ? "可以使用少量表情（最多 1 个）" : "不要使用表情符号"
        let avoidText = boardAvoidText(extraAvoid)
        let system = """
        你是用户的微信代笔。用户会给你一段他想发出去的话，你只帮他改表达，不改变原意、事实、立场和态度。
        \(humanToneRules)
        \(humanLengthRule)
        - 保留用户原本的口吻、个性、关系和分寸；不要写成情书、作文或客服话术。
        - 不增加没说过的事实、细节、承诺、道歉程度或亲密称呼；不删掉关键信息。
        - 不要为了“高情商”把话说圆、说满、说漂亮；原话直一点、冲一点，也可以保留。
        - 每条候选只换表达，不改意思；开头和句式不要一样，不要都变成“我想说…”或“其实…”。
        - 短句和标准：messages 只有一条，text 与 messages[0] 相同；三连发：messages 返回 2-3 条，text 为拼接。
        - 必须返回 \(settingsCount) 条候选；每条 tag 用 2-4 个字。
        - 不重复 avoid 中的句子。
        - 只输出严格合法的 JSON，不要 markdown、解释或分析。格式：
        {"replies":[{"tag":"角度","text":"要发的完整内容","messages":["要发的文本"]}]}
        """

        let user = """
        润色风格：\(styleText)
        长度：\(boardLengthLabel())
        表情：\(emojiNote)
        候选数量：\(settingsCount)
        用户原话：\(sourceText)
        不要重复的旧表达：
        \(avoidText)
        只写像用户本人会发的话，不要AI腔，不要扩写。
        """

        return [
            ["role": "system", "content": system],
            ["role": "user", "content": user]
        ]
    }

    private func parseAIResponse(_ data: Data, provider: String) throws -> AIResult {
        let envelope = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard
            let choices = envelope?["choices"] as? [[String: Any]],
            let message = choices.first?["message"] as? [String: Any],
            let rawContent = message["content"] as? String
        else {
            throw NSError(domain: "HeartKeyboard", code: 1, userInfo: [NSLocalizedDescriptionKey: "AI response is empty"])
        }

        var content = rawContent.trimmingCharacters(in: .whitespacesAndNewlines)
        if let start = content.firstIndex(of: "{"), let end = content.lastIndex(of: "}"), start < end {
            content = String(content[start...end])
        }
        guard
            let contentData = content.data(using: .utf8),
            let root = try JSONSerialization.jsonObject(with: contentData) as? [String: Any],
            let rawReplies = root["replies"] as? [[String: Any]]
        else {
            throw NSError(domain: "HeartKeyboard", code: 2, userInfo: [NSLocalizedDescriptionKey: "AI JSON is invalid"])
        }

        let analysis = (root["analysis"] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        var replies: [ReplyOption] = []

        for item in rawReplies {
            guard replies.count < settingsCount else {
                break
            }
            let tag = (item["tag"] as? String)?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let text = (item["text"] as? String)?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let rawMessages = (item["messages"] as? [String])?
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty } ?? []

            var messages: [String] = []
            var finalText = ""

            if settingsLength == "triple" {
                if !rawMessages.isEmpty {
                    messages = Array(rawMessages.prefix(3))
                    finalText = messages.joined()
                } else if let text = text, !text.isEmpty {
                    messages = [text]
                    finalText = text
                } else {
                    continue
                }
            } else {
                if let text = text, !text.isEmpty {
                    finalText = text
                    messages = [text]
                } else if !rawMessages.isEmpty {
                    finalText = rawMessages.joined(separator: " ")
                    messages = [finalText]
                } else {
                    continue
                }
            }

            guard !finalText.isEmpty else {
                continue
            }
            replies.append(ReplyOption(
                tag: (tag?.isEmpty ?? true) ? "候选" : (tag ?? "候选"),
                text: finalText,
                messages: messages
            ))
        }

        guard !replies.isEmpty else {
            throw NSError(domain: "HeartKeyboard", code: 3, userInfo: [NSLocalizedDescriptionKey: "AI returned no replies"])
        }

        return AIResult(
            analysis: (analysis?.isEmpty ?? true) ? "AI 建议" : (analysis ?? "AI 建议"),
            replies: replies,
            provider: provider
        )
    }

    private func applyAIResult(_ result: AIResult) {
        loadingIndicator.stopAnimating()
        aiFailureDiagnostic = nil
        replies = result.replies
        replyIndex = 0
        tripleIndex = 0
        insertResetWorkItem?.cancel()
        copyResetWorkItem?.cancel()
        let prefix: String
        if result.provider == "DeepSeek" {
            prefix = "AI付费 · "
        } else if result.provider == "Pollinations" {
            prefix = "AI备用 · "
        } else {
            prefix = "AI免费 · "
        }
        analysisLabel.text = prefix + result.analysis
        renderCurrentReply()
        renderBoardResultsIfNeeded()
    }

    private func renderCurrentReply() {
        guard replies.indices.contains(replyIndex) else {
            showMessage("没有可用的回复，请重新读取一次。", title: "生成失败")
            return
        }

        let reply = replies[replyIndex]
        let messages = reply.displayMessages
        let isTriple = settingsLength == "triple" && messages.count > 1

        if isTriple {
            tripleIndex = min(max(tripleIndex, 0), messages.count - 1)
            let numbered = messages.enumerated().map { index, message in
                "\(index + 1). \(message)"
            }.joined(separator: "\n")
            replyLabel.attributedText = replyDisplayText(styledText(numbered, fontSize: 13.5))
            copyButton.isHidden = true
        } else {
            tripleIndex = 0
            replyLabel.attributedText = replyDisplayText(styledText(reply.text))
            copyButton.isHidden = false
        }

        pageLabel.text = "\(replyIndex + 1)/\(replies.count)"
        updateActionButtons()
    }

    private func replyDisplayText(_ body: NSAttributedString) -> NSAttributedString {
        guard let diagnostic = aiFailureDiagnostic, !diagnostic.isEmpty else {
            return body
        }
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = 2
        let prefix = NSAttributedString(
            string: "AI连不上：\(diagnostic)\n",
            attributes: [
                .font: UIFont.systemFont(ofSize: 11, weight: .medium),
                .foregroundColor: UIColor.secondaryLabel,
                .paragraphStyle: paragraph
            ]
        )
        let combined = NSMutableAttributedString(attributedString: prefix)
        combined.append(body)
        return combined
    }

    @objc private func readClipboardTapped() {
        guard
            let raw = UIPasteboard.general.string?.trimmingCharacters(in: .whitespacesAndNewlines),
            !raw.isEmpty
        else {
            showMessage(
            "没读到文字。请确认已经复制她的话，并打开 设置 → 键盘 → 只愿 → 允许完全访问。",
                title: "读取失败"
            )
            return
        }

        sourceText = String(raw.prefix(1000))
        let preview = sourceText.replacingOccurrences(of: "\n", with: " ")
        sourceLabel.text = "已读取：" + preview
        resetReplyPosition()
        feedback.impactOccurred()
        generateReplies()
    }

    @objc private func dismissKeyboardTapped() {
        hideCandidatePanel()
        inputModePanelView.isHidden = true
        dismissKeyboard()
    }

    @objc private func settingsTapped() {
        candidatePanelView.isHidden = true
        refreshSettingsControls()
        settingsView.isHidden = false
    }

    @objc private func settingsDoneTapped() {
        settingsView.isHidden = true
        guard keyboardPane != .typing, !sourceText.isEmpty else {
            return
        }
        batchPage = 0
        replyIndex = 0
        tripleIndex = 0
        insertResetWorkItem?.cancel()
        generateReplies()
    }

    @objc private func intentButtonTapped() {
        rebuildIntentMenu()
    }

    @objc private func personalityButtonTapped() {
        rebuildPersonalityMenu()
    }

    @objc private func lengthChanged() {
        let index = min(max(lengthControl.selectedSegmentIndex, 0), lengthKeys.count - 1)
        settingsLength = lengthKeys[index]
        UserDefaults.standard.set(settingsLength, forKey: lengthDefaultsKey)
    }

    @objc private func styleChanged() {
        let index = min(max(styleControl.selectedSegmentIndex, 0), styleKeys.count - 1)
        settingsStyle = styleKeys[index]
        UserDefaults.standard.set(settingsStyle, forKey: styleDefaultsKey)
    }

    @objc private func emojiChanged() {
        settingsEmoji = emojiSwitch.isOn
        UserDefaults.standard.set(settingsEmoji, forKey: emojiDefaultsKey)
    }

    @objc private func countChanged() {
        settingsCount = countControl.selectedSegmentIndex == 0 ? 3 : 6
        UserDefaults.standard.set(settingsCount, forKey: countDefaultsKey)
    }

    @objc private func aiSwitchChanged() {
        aiEnabled = aiSwitch.isOn
        UserDefaults.standard.set(aiEnabled, forKey: aiEnabledDefaultsKey)
    }

    private func rebuildAIKeyMenu() {
        let hasKey = !aiKey.isEmpty || !deepSeekKey.isEmpty
        aiKeyButton.setTitle(hasKey ? "修改Key" : "粘贴Key", for: .normal)

        var actions: [UIAction] = []
        let deepSeekTitle = (deepSeekKey.isEmpty ? "粘贴" : "修改") + " DeepSeek 付费 Key"
        actions.append(UIAction(title: deepSeekTitle) { [weak self] _ in
            self?.pasteDeepSeekKey()
        })
        let zhipuTitle = (aiKey.isEmpty ? "粘贴" : "修改") + " 智谱 免费 Key"
        actions.append(UIAction(title: zhipuTitle) { [weak self] _ in
            self?.pasteZhipuKey()
        })
        if !deepSeekKey.isEmpty {
            actions.append(UIAction(
                title: "清除 DeepSeek Key（改用免费）",
                attributes: .destructive
            ) { [weak self] _ in
                self?.clearDeepSeekKey()
            })
        }
        if !aiKey.isEmpty {
            actions.append(UIAction(
                title: "清除 智谱 Key",
                attributes: .destructive
            ) { [weak self] _ in
                self?.clearZhipuKey()
            })
        }
        aiKeyButton.menu = UIMenu(title: "AI API Key", children: actions)
        aiKeyButton.showsMenuAsPrimaryAction = true
    }

    private func pasteDeepSeekKey() {
        let key = UIPasteboard.general.string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard key.hasPrefix("sk-"), key.count >= 20, !key.contains(where: { $0.isWhitespace }) else {
            showAIKeyPasteError()
            return
        }
        deepSeekKey = key
        UserDefaults.standard.set(key, forKey: deepSeekKeyDefaultsKey)
        enableAIAfterKeySaved()
    }

    private func pasteZhipuKey() {
        let key = UIPasteboard.general.string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard key.count >= 20, key.contains("."), !key.contains(where: { $0.isWhitespace }) else {
            showAIKeyPasteError()
            return
        }
        aiKey = key
        UserDefaults.standard.set(key, forKey: aiKeyDefaultsKey)
        enableAIAfterKeySaved()
    }

    private func enableAIAfterKeySaved() {
        aiEnabled = true
        aiSwitch.isOn = true
        UserDefaults.standard.set(true, forKey: aiEnabledDefaultsKey)
        aiKeyTitleResetWorkItem?.cancel()
        rebuildAIKeyMenu()
        aiKeyButton.setTitle("已存Key", for: .normal)
        let work = DispatchWorkItem { [weak self] in
            self?.rebuildAIKeyMenu()
        }
        aiKeyTitleResetWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2, execute: work)
        notificationFeedback.notificationOccurred(.success)
    }

    private func showAIKeyPasteError() {
        aiKeyTitleResetWorkItem?.cancel()
        aiKeyButton.setTitle("Key无效", for: .normal)
        let work = DispatchWorkItem { [weak self] in
            self?.rebuildAIKeyMenu()
        }
        aiKeyTitleResetWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5, execute: work)
        notificationFeedback.notificationOccurred(.error)
    }

    private func clearDeepSeekKey() {
        deepSeekKey = ""
        UserDefaults.standard.removeObject(forKey: deepSeekKeyDefaultsKey)
        aiKeyTitleResetWorkItem?.cancel()
        rebuildAIKeyMenu()
    }

    private func clearZhipuKey() {
        aiKey = ""
        UserDefaults.standard.removeObject(forKey: aiKeyDefaultsKey)
        aiKeyTitleResetWorkItem?.cancel()
        rebuildAIKeyMenu()
    }

    @objc private func allCandidatesTapped() {
        guard !replies.isEmpty else {
            return
        }
        showAllCandidates()
    }

    @objc private func backspaceTouchDown() {
        textDocumentProxy.deleteBackward()
        stopDeleteTimers()
        let delay = Timer(timeInterval: 0.35, repeats: false) { [weak self] _ in
            guard let self = self else {
                return
            }
            let repeatTimer = Timer(timeInterval: 0.09, repeats: true) { [weak self] _ in
                self?.textDocumentProxy.deleteBackward()
            }
            self.deleteRepeatTimer = repeatTimer
            RunLoop.main.add(repeatTimer, forMode: .common)
        }
        deleteDelayTimer = delay
        RunLoop.main.add(delay, forMode: .common)
    }

    @objc private func backspaceTouchUp() {
        stopDeleteTimers()
    }

    private func stopDeleteTimers() {
        deleteDelayTimer?.invalidate()
        deleteDelayTimer = nil
        deleteRepeatTimer?.invalidate()
        deleteRepeatTimer = nil
    }

    @objc private func sendTapped() {
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        let selected = textDocumentProxy.selectedText ?? ""
        let after = textDocumentProxy.documentContextAfterInput ?? ""
        guard !(before + selected + after).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            sourceLabel.text = "输入框里还没有文字"
            notificationFeedback.notificationOccurred(.warning)
            return
        }
        textDocumentProxy.insertText("\n")
        feedback.impactOccurred()
    }

    @objc private func modeChanged() {
        UserDefaults.standard.set(currentModeKey(), forKey: modeDefaultsKey)
        guard !sourceText.isEmpty else {
            return
        }
        batchPage = 0
        replyIndex = 0
        tripleIndex = 0
        insertResetWorkItem?.cancel()
        generateReplies()
    }

    @objc private func previousTapped() {
        guard replies.count > 1 else {
            return
        }
        replyIndex = (replyIndex - 1 + replies.count) % replies.count
        tripleIndex = 0
        insertResetWorkItem?.cancel()
        feedback.impactOccurred()
        renderCurrentReply()
    }

    @objc private func nextTapped() {
        guard replies.count > 1 else {
            return
        }
        replyIndex = (replyIndex + 1) % replies.count
        tripleIndex = 0
        insertResetWorkItem?.cancel()
        feedback.impactOccurred()
        renderCurrentReply()
    }

    @objc private func againTapped() {
        guard !replies.isEmpty else {
            return
        }
        batchPage = (batchPage + 1) % 6
        replyIndex = 0
        tripleIndex = 0
        insertResetWorkItem?.cancel()
        feedback.impactOccurred()
        generateReplies(extraAvoid: replies.map { $0.text })
    }

    @objc private func copyTapped() {
        guard replies.indices.contains(replyIndex) else {
            return
        }
        let reply = replies[replyIndex]
        UIPasteboard.general.string = reply.text
        rememberUsed(reply.text)
        feedback.impactOccurred()
        copyButton.setTitle("已复制", for: .normal)
        copyResetWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.copyButton.setTitle("复制", for: .normal)
        }
        copyResetWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2, execute: work)
    }

    @objc private func insertTapped() {
        guard replies.indices.contains(replyIndex) else {
            return
        }

        let reply = replies[replyIndex]
        let messages = reply.displayMessages
        let isTriple = settingsLength == "triple" && messages.count > 1

        if isTriple {
            guard tripleIndex < messages.count else {
                return
            }
            let safeIndex = min(max(tripleIndex, 0), messages.count - 1)
            textDocumentProxy.insertText(messages[safeIndex])
            rememberUsed(reply.text)
            feedback.impactOccurred()
            tripleIndex = safeIndex + 1
            insertResetWorkItem?.cancel()
            updateActionButtons()
            return
        }

        textDocumentProxy.insertText(reply.text)
        rememberUsed(reply.text)
        feedback.impactOccurred()
        insertResetWorkItem?.cancel()
        insertButton.setTitle("已填入", for: .normal)
        let work = DispatchWorkItem { [weak self] in
            self?.updateActionButtons()
        }
        insertResetWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2, execute: work)
    }
}

extension KeyboardViewController: TypingKeyboardViewDelegate {
    func typingKeyboardView(_ view: TypingKeyboardView, didChangeMode mode: TypingMode) {
        candidatePanelView.isHidden = true
        typingLayoutMode = mode
        UserDefaults.standard.set(mode.rawValue, forKey: typingLayoutDefaultsKey)
        let hadPinyinState = lastPinyinState != nil
        commitPinyinCompositionIfNeeded()
        if hadPinyinState {
            _ = pinyinBridge.reset()
        }
        lastPinyinState = nil

        if mode == .pinyin26 || mode == .pinyin9 {
            guard pinyinBridge.isAvailable else {
                showPinyinUnavailable()
                return
            }
            let engineMode = mode == .pinyin9 ? "t9" : "pinyin"
            if let state = pinyinBridge.setMode(engineMode) {
                pinyinBridge.setContext(textDocumentProxy.documentContextBeforeInput ?? "")
                applyPinyinState(state)
            } else {
                showPinyinUnavailable()
            }
        } else {
            typingView.clearCandidates()
        }
    }

    func typingKeyboardView(_ view: TypingKeyboardView, didInput text: String) {
        let mode = view.mode
        if mode == .pinyin26 || mode == .pinyin9 {
            let isPinyinKey: Bool
            if mode == .pinyin26 {
                if text.count == 1, let scalar = text.unicodeScalars.first {
                    isPinyinKey = scalar.value >= 97 && scalar.value <= 122
                } else {
                    isPinyinKey = false
                }
            } else {
                isPinyinKey = text.count == 1 && "23456789".contains(text)
            }

            if isPinyinKey {
                guard pinyinBridge.isAvailable else {
                    showPinyinUnavailable()
                    return
                }
                if let action = pinyinBridge.char(text) {
                    handlePinyinAction(action)
                    feedback.impactOccurred()
                } else {
                    showPinyinUnavailable()
                }
                return
            }

            commitPinyinCompositionIfNeeded()
        }
        insertTypedText(text)
    }

    func typingKeyboardViewDidBackspace(_ view: TypingKeyboardView) {
        if view.mode == .pinyin26 || view.mode == .pinyin9,
           let state = lastPinyinState,
           !state.preedit.isEmpty,
           pinyinBridge.isAvailable,
           let action = pinyinBridge.key("back") {
            handlePinyinAction(action)
            feedback.impactOccurred()
            return
        }

        textDocumentProxy.deleteBackward()
        if lastPinyinState != nil {
            pinyinBridge.setContext(textDocumentProxy.documentContextBeforeInput ?? "")
        }
        feedback.impactOccurred()
    }

    func typingKeyboardViewDidSpace(_ view: TypingKeyboardView) {
        if view.mode == .pinyin26 || view.mode == .pinyin9,
           let state = lastPinyinState,
           !state.preedit.isEmpty,
           pinyinBridge.isAvailable,
           let action = pinyinBridge.key("space") {
            handlePinyinAction(action)
            feedback.impactOccurred()
            return
        }
        insertTypedText(" ")
    }

    func typingKeyboardViewDidCommitFirst(_ view: TypingKeyboardView) {
        guard view.mode == .pinyin26 || view.mode == .pinyin9,
              let state = lastPinyinState,
              !state.preedit.isEmpty,
              pinyinBridge.isAvailable,
              let action = pinyinBridge.select(0) else {
            return
        }
        handlePinyinAction(action)
        feedback.impactOccurred()
    }

    func typingKeyboardViewDidSend(_ view: TypingKeyboardView) {
        commitPinyinCompositionIfNeeded()
        sendTapped()
    }

    func typingKeyboardViewDidInsertNewline(_ view: TypingKeyboardView) {
        commitPinyinCompositionIfNeeded()
        textDocumentProxy.insertText("\n")
        feedback.impactOccurred()
    }

    func typingKeyboardView(_ view: TypingKeyboardView, didSelectCandidateAt index: Int) {
        guard view.mode == .pinyin26 || view.mode == .pinyin9,
              pinyinBridge.isAvailable,
              let action = pinyinBridge.select(index) else {
            return
        }
        handlePinyinAction(action)
        feedback.impactOccurred()
    }

    func typingKeyboardView(_ view: TypingKeyboardView, didRequestPageChange delta: Int) {
        guard view.mode == .pinyin26 || view.mode == .pinyin9,
              pinyinBridge.isAvailable,
              let action = pinyinBridge.key(delta < 0 ? "pgup" : "pgdn") else {
            return
        }
        handlePinyinAction(action)
        feedback.impactOccurred()
    }

    func typingKeyboardViewDidRequestCandidatePanel(_ view: TypingKeyboardView) {
        guard view.mode == .pinyin26 || view.mode == .pinyin9,
              keyboardPane == .typing,
              lastPinyinState != nil else {
            return
        }
        presentCandidatePanel(resetPage: true)
        feedback.impactOccurred()
    }
}

extension KeyboardViewController: ReplyBoardViewDelegate {
    func replyBoardViewDidRequestPaste(_ view: ReplyBoardView) {
        _ = loadBoardSourceFromClipboard()
    }

    func replyBoardViewDidRequestScreenshot(_ view: ReplyBoardView) {
        recognizeClipboardScreenshotForBoard()
    }

    func replyBoardView(_ view: ReplyBoardView, didSelectStyle style: ReplyBoardStyle) {
        boardStyleKey = style.key
        view.setSelectedStyleKey(style.key)
        if sourceText.isEmpty {
            guard loadBoardSourceFromClipboard() else {
                return
            }
        }
        batchPage = 0
        replyIndex = 0
        tripleIndex = 0
        insertResetWorkItem?.cancel()
        generateReplies()
    }

    func replyBoardViewDidRequestRefresh(_ view: ReplyBoardView) {
        guard !sourceText.isEmpty else {
            view.showToast("先粘贴或截图识别对方的话")
            return
        }
        batchPage = (batchPage + 1) % 6
        replyIndex = 0
        tripleIndex = 0
        insertResetWorkItem?.cancel()
        generateReplies(extraAvoid: replies.map { $0.text })
    }

    func replyBoardView(_ view: ReplyBoardView, didSelectReplyAt index: Int) {
        insertBoardReply(at: index)
    }

    func replyBoardViewDidRequestBack(_ view: ReplyBoardView) {
        view.showStyles(keepSource: true)
        view.setSelectedStyleKey(boardStyleKey)
    }

    func replyBoardViewDidRequestClear(_ view: ReplyBoardView) {
        clearBoard()
    }

    func replyBoardViewDidRequestSend(_ view: ReplyBoardView) {
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        let selected = textDocumentProxy.selectedText ?? ""
        let after = textDocumentProxy.documentContextAfterInput ?? ""
        guard !(before + selected + after).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            view.showToast("输入框里还没有文字")
            return
        }
        sendTapped()
    }

    func replyBoardViewDidRequestBackspace(_ view: ReplyBoardView) {
        textDocumentProxy.deleteBackward()
        lastInsertedBoardReply = nil
        feedback.impactOccurred()
    }
}

extension KeyboardViewController: InputModePanelViewDelegate {
    func inputModePanelDidRequestClose(_ view: InputModePanelView) {
        hideInputModePanel()
        feedback.impactOccurred()
    }

    func inputModePanelDidRequestSettings(_ view: InputModePanelView) {
        settingsTapped()
    }

    func inputModePanel(_ view: InputModePanelView, didSelectMode mode: TypingMode) {
        typingView.chooseMode(mode)
        hideInputModePanel()
        feedback.impactOccurred()
    }

    func inputModePanel(_ view: InputModePanelView, didChangeKeyboardHeight height: CGFloat) {
        setKeyboardHeight(height)
    }

    func inputModePanel(_ view: InputModePanelView, didSelectSkin skin: KeyboardSkin) {
        keyboardSkin = skin
        UserDefaults.standard.set(skin.key, forKey: keyboardSkinDefaultsKey)
        typingView.applySkin(skin)
        applySkinToChrome(skin)
        hideInputModePanel()
        feedback.impactOccurred()
    }
}

extension KeyboardViewController: CandidatePanelViewDelegate {
    func candidatePanelDidRequestClose(_ view: CandidatePanelView) {
        hideCandidatePanel()
        feedback.impactOccurred()
    }

    func candidatePanel(_ view: CandidatePanelView, didSelectCandidateAt index: Int) {
        guard typingView.mode == .pinyin26 || typingView.mode == .pinyin9,
              pinyinBridge.isAvailable,
              let action = pinyinBridge.selectAbsolute(index) else {
            return
        }
        handlePinyinAction(action)
        hideCandidatePanel()
        feedback.impactOccurred()
    }

    func candidatePanel(_ view: CandidatePanelView, didSelectSyllable syllable: String) {
        guard typingView.mode == .pinyin26 || typingView.mode == .pinyin9,
              pinyinBridge.isAvailable else {
            return
        }
        let target: String? = lastPinyinState?.activeSyllable == syllable ? nil : syllable
        guard let state = pinyinBridge.setSyllableFilter(target) else {
            return
        }
        lastPinyinState = state
        applyPinyinState(state)
        presentCandidatePanel(resetPage: true)
        feedback.impactOccurred()
    }
}
