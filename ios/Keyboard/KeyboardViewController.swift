import UIKit

final class KeyboardViewController: UIInputViewController {
    private struct SettingOption {
        let key: String
        let label: String
    }

    private let engine = ReplyEngine()
    private let modeKeys = ["amb", "love", "friend", "soothe"]
    private let modeDefaultsKey = "heartKeyboardMode"
    private let intentDefaultsKey = "heartKeyboardIntent"
    private let lengthDefaultsKey = "heartKeyboardLength"
    private let styleDefaultsKey = "heartKeyboardStyle"
    private let personalityDefaultsKey = "heartKeyboardPersonality"
    private let emojiDefaultsKey = "heartKeyboardEmoji"
    private let recentDefaultsKey = "heartKeyboardRecent"
    private let feedback = UIImpactFeedbackGenerator(style: .light)

    private let intentOptions: [SettingOption] = [
        SettingOption(key: "auto", label: "自动识别"),
        SettingOption(key: "coquettish", label: "撒娇"),
        SettingOption(key: "apologize", label: "道歉"),
        SettingOption(key: "invite", label: "约见面"),
        SettingOption(key: "refuse", label: "拒绝"),
        SettingOption(key: "makeup", label: "冷战和好")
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
    private let globeButton = UIButton(type: .system)
    private let brandLabel = UILabel()
    private let readButton = UIButton(type: .system)
    private let dismissButton = UIButton(type: .system)
    private let settingsButton = UIButton(type: .system)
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

    private let settingsView = UIView()
    private let intentButton = UIButton(type: .system)
    private let personalityButton = UIButton(type: .system)
    private let lengthControl = UISegmentedControl(items: ["短句", "标准", "三连发"])
    private let styleControl = UISegmentedControl(items: ["克制", "自然", "直球"])
    private let emojiSwitch = UISwitch()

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
    private var recentReplies: [String] = []

    private var insertResetWorkItem: DispatchWorkItem?
    private var copyResetWorkItem: DispatchWorkItem?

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
        loadSettings()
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
        replyLabel.numberOfLines = 6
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
        contentView.addSubview(settingsButton)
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
            headerStack.trailingAnchor.constraint(lessThanOrEqualTo: settingsButton.leadingAnchor, constant: -6),

            readButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -10),
            readButton.centerYAnchor.constraint(equalTo: headerStack.centerYAnchor),
            readButton.heightAnchor.constraint(equalToConstant: 32),

            dismissButton.trailingAnchor.constraint(equalTo: readButton.leadingAnchor, constant: -6),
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

        configureSettingsView()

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

    private func configureSettingsView() {
        settingsView.translatesAutoresizingMaskIntoConstraints = false
        settingsView.backgroundColor = .systemBackground
        settingsView.isHidden = true
        contentView.addSubview(settingsView)

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = "心语设置"
        titleLabel.font = .systemFont(ofSize: 16, weight: .bold)
        titleLabel.textColor = .label

        let doneButton = UIButton(type: .system)
        doneButton.translatesAutoresizingMaskIntoConstraints = false
        doneButton.setTitle("完成", for: .normal)
        doneButton.setTitleColor(.white, for: .normal)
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
        lengthControl.addTarget(self, action: #selector(lengthChanged), for: .valueChanged)
        styleControl.addTarget(self, action: #selector(styleChanged), for: .valueChanged)

        emojiSwitch.translatesAutoresizingMaskIntoConstraints = false
        emojiSwitch.onTintColor = brandColor
        emojiSwitch.addTarget(self, action: #selector(emojiChanged), for: .valueChanged)

        let sceneRow = makeSettingsRow(title: "场景", control: intentButton)
        let lengthRow = makeSettingsRow(title: "长度", control: lengthControl)
        let styleRow = makeSettingsRow(title: "风格", control: styleControl)
        let personalityRow = makeSettingsRow(title: "她的性格", control: personalityButton)
        let emojiRow = makeEmojiRow()

        let settingsStack = UIStackView(arrangedSubviews: [
            sceneRow, lengthRow, styleRow, personalityRow, emojiRow
        ])
        settingsStack.translatesAutoresizingMaskIntoConstraints = false
        settingsStack.axis = .vertical
        settingsStack.alignment = .fill
        settingsStack.spacing = 7

        let noteLabel = UILabel()
        noteLabel.translatesAutoresizingMaskIntoConstraints = false
        noteLabel.text = "最近用过的句子会自动避开"
        noteLabel.font = .systemFont(ofSize: 10.5, weight: .regular)
        noteLabel.textColor = .secondaryLabel

        settingsView.addSubview(titleLabel)
        settingsView.addSubview(doneButton)
        settingsView.addSubview(settingsStack)
        settingsView.addSubview(noteLabel)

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
            settingsStack.trailingAnchor.constraint(equalTo: settingsView.trailingAnchor, constant: -14),

            noteLabel.topAnchor.constraint(equalTo: settingsStack.bottomAnchor, constant: 6),
            noteLabel.leadingAnchor.constraint(equalTo: settingsView.leadingAnchor, constant: 14),
            noteLabel.trailingAnchor.constraint(equalTo: settingsView.trailingAnchor, constant: -14),
            noteLabel.bottomAnchor.constraint(lessThanOrEqualTo: contentView.safeAreaLayoutGuide.bottomAnchor, constant: -8)
        ])

        refreshSettingsControls()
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
            .foregroundColor: UIColor.white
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

        settingsEmoji = defaults.bool(forKey: emojiDefaultsKey)
        recentReplies = defaults.stringArray(forKey: recentDefaultsKey) ?? []
    }

    private func refreshSettingsControls() {
        if let index = lengthKeys.firstIndex(of: settingsLength) {
            lengthControl.selectedSegmentIndex = index
        }
        if let index = styleKeys.firstIndex(of: settingsStyle) {
            styleControl.selectedSegmentIndex = index
        }
        emojiSwitch.isOn = settingsEmoji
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
        insertResetWorkItem?.cancel()
        copyResetWorkItem?.cancel()
        replies = []
        replyIndex = 0
        tripleIndex = 0
        analysisLabel.text = title
        replyLabel.attributedText = styledText(message)
        pageLabel.text = "0/0"
        updateActionButtons()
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
            "emoji": settingsEmoji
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
        analysisLabel.text = payload.analysis
        renderCurrentReply()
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
            replyLabel.attributedText = styledText(numbered, fontSize: 13.5)
            copyButton.isHidden = true
        } else {
            tripleIndex = 0
            replyLabel.attributedText = styledText(reply.text)
            copyButton.isHidden = false
        }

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
        resetReplyPosition()
        feedback.impactOccurred()
        generateReplies()
    }

    @objc private func dismissKeyboardTapped() {
        dismissKeyboard()
    }

    @objc private func settingsTapped() {
        refreshSettingsControls()
        settingsView.isHidden = false
    }

    @objc private func settingsDoneTapped() {
        settingsView.isHidden = true
        guard !sourceText.isEmpty else {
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
        generateReplies()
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
