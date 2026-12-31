import UIKit

protocol InputModePanelViewDelegate: AnyObject {
    func inputModePanelDidRequestClose(_ view: InputModePanelView)
    func inputModePanelDidRequestSettings(_ view: InputModePanelView)
    func inputModePanel(_ view: InputModePanelView, didSelectMode mode: TypingMode)
    func inputModePanel(_ view: InputModePanelView, didChangeKeyboardHeight height: CGFloat)
    func inputModePanel(_ view: InputModePanelView, didChangeHideModeBar hidden: Bool)
}

final class InputModePanelView: UIView {
    weak var delegate: InputModePanelViewDelegate?

    private let tabTitles = ["输入方式", "键盘模式", "主题布局"]
    private let backButton = UIButton(type: .system)
    private let settingsButton = UIButton(type: .system)
    private let tabStack = UIStackView()
    private let contentCard = UIView()
    private let inputModesPage = UIView()
    private let keyboardModePage = UIView()
    private let themePage = UIView()
    private let modeRowsStack = UIStackView()
    private let heightValueLabel = UILabel()
    private let heightSlider = UISlider()
    private let hideModeBarSwitch = UISwitch()
    private let hintLabel = UILabel()

    private var tabButtons: [UIButton] = []
    private var tabUnderlines: [UIView] = []
    private var modeTiles: [ModeTileControl] = []
    private var currentMode: TypingMode = .pinyin9
    private var currentHeight: CGFloat = 366
    private var hideModeBar = false

    private let modes: [(mode: TypingMode, icon: String, title: String)] = [
        (.pinyin9, "9", "中文9键"),
        (.pinyin26, "26", "中文26键"),
        (.english, "EN", "英文26键"),
        (.symbols, "123", "数字符号"),
        (.emoji, "😀", "表情")
    ]

    init() {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        isHidden = true
        configureView()
        selectTab(0)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func present(mode: TypingMode, height: CGFloat, hideModeBar: Bool) {
        currentMode = mode
        currentHeight = height
        self.hideModeBar = hideModeBar
        heightSlider.value = Float(height)
        heightValueLabel.text = "\(Int(height.rounded()))"
        hideModeBarSwitch.isOn = hideModeBar
        selectTab(0)
        updateModeSelection()
    }

    private func configureView() {
        backgroundColor = .systemGroupedBackground

        backButton.translatesAutoresizingMaskIntoConstraints = false
        backButton.setImage(UIImage(systemName: "chevron.left"), for: .normal)
        backButton.tintColor = .label
        backButton.accessibilityLabel = "收起输入方式"
        backButton.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            self.delegate?.inputModePanelDidRequestClose(self)
        }, for: .touchUpInside)

        settingsButton.translatesAutoresizingMaskIntoConstraints = false
        settingsButton.setImage(UIImage(systemName: "gearshape"), for: .normal)
        settingsButton.tintColor = .label
        settingsButton.accessibilityLabel = "打开设置"
        settingsButton.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            self.delegate?.inputModePanelDidRequestSettings(self)
        }, for: .touchUpInside)

        tabStack.translatesAutoresizingMaskIntoConstraints = false
        tabStack.axis = .horizontal
        tabStack.alignment = .fill
        tabStack.distribution = .fillEqually
        tabStack.spacing = 4
        for (index, title) in tabTitles.enumerated() {
            let button = UIButton(type: .system)
            button.setTitle(title, for: .normal)
            button.titleLabel?.font = .systemFont(ofSize: 13, weight: .medium)
            button.setTitleColor(.secondaryLabel, for: .normal)
            button.addAction(UIAction { [weak self] _ in
                self?.selectTab(index)
            }, for: .touchUpInside)
            tabButtons.append(button)

            let underline = UIView()
            underline.translatesAutoresizingMaskIntoConstraints = false
            underline.backgroundColor = .clear
            underline.heightAnchor.constraint(equalToConstant: 2).isActive = true
            tabUnderlines.append(underline)

            let container = UIStackView(arrangedSubviews: [button, underline])
            container.axis = .vertical
            container.alignment = .fill
            container.spacing = 0
            tabStack.addArrangedSubview(container)
        }

        let topBar = UIView()
        topBar.translatesAutoresizingMaskIntoConstraints = false
        topBar.addSubview(backButton)
        topBar.addSubview(tabStack)
        topBar.addSubview(settingsButton)
        addSubview(topBar)

        contentCard.translatesAutoresizingMaskIntoConstraints = false
        contentCard.backgroundColor = .secondarySystemGroupedBackground
        contentCard.layer.cornerRadius = 18
        contentCard.layer.cornerCurve = .continuous
        addSubview(contentCard)

        configureInputModesPage()
        configureKeyboardModePage()
        configureThemePage()

        for page in [inputModesPage, keyboardModePage, themePage] {
            page.translatesAutoresizingMaskIntoConstraints = false
        }
        contentCard.addSubview(inputModesPage)
        contentCard.addSubview(keyboardModePage)
        contentCard.addSubview(themePage)

        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: topAnchor),
            topBar.leadingAnchor.constraint(equalTo: leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: trailingAnchor),
            topBar.heightAnchor.constraint(equalToConstant: 44),

            backButton.leadingAnchor.constraint(equalTo: topBar.leadingAnchor, constant: 8),
            backButton.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),
            backButton.widthAnchor.constraint(equalToConstant: 30),
            backButton.heightAnchor.constraint(equalToConstant: 32),

            settingsButton.trailingAnchor.constraint(equalTo: topBar.trailingAnchor, constant: -8),
            settingsButton.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),
            settingsButton.widthAnchor.constraint(equalToConstant: 30),
            settingsButton.heightAnchor.constraint(equalToConstant: 32),

            tabStack.leadingAnchor.constraint(equalTo: backButton.trailingAnchor, constant: 6),
            tabStack.trailingAnchor.constraint(equalTo: settingsButton.leadingAnchor, constant: -6),
            tabStack.topAnchor.constraint(equalTo: topBar.topAnchor, constant: 4),
            tabStack.bottomAnchor.constraint(equalTo: topBar.bottomAnchor, constant: -2),

            contentCard.topAnchor.constraint(equalTo: topBar.bottomAnchor, constant: 6),
            contentCard.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            contentCard.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            contentCard.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor, constant: -8)
        ])

        for page in [inputModesPage, keyboardModePage, themePage] {
            NSLayoutConstraint.activate([
                page.topAnchor.constraint(equalTo: contentCard.topAnchor, constant: 12),
                page.leadingAnchor.constraint(equalTo: contentCard.leadingAnchor, constant: 14),
                page.trailingAnchor.constraint(equalTo: contentCard.trailingAnchor, constant: -14),
                page.bottomAnchor.constraint(equalTo: contentCard.bottomAnchor, constant: -12)
            ])
        }
        keyboardModePage.isHidden = true
        themePage.isHidden = true
    }

    private func configureInputModesPage() {
        modeRowsStack.translatesAutoresizingMaskIntoConstraints = false
        modeRowsStack.axis = .vertical
        modeRowsStack.alignment = .fill
        modeRowsStack.spacing = 4
        inputModesPage.addSubview(modeRowsStack)

        hintLabel.translatesAutoresizingMaskIntoConstraints = false
        hintLabel.text = "选择后会记住，下次打开还是这个输入方式。"
        hintLabel.font = .systemFont(ofSize: 11.5, weight: .regular)
        hintLabel.textColor = .secondaryLabel
        hintLabel.numberOfLines = 1
        inputModesPage.addSubview(hintLabel)

        let columns = 3
        let rowCount = (modes.count + columns - 1) / columns
        for rowIndex in 0..<rowCount {
            let row = UIStackView()
            row.axis = .horizontal
            row.alignment = .fill
            row.distribution = .fillEqually
            row.spacing = 6
            for column in 0..<columns {
                let index = rowIndex * columns + column
                if index < modes.count {
                    let item = modes[index]
                    let tile = ModeTileControl(icon: item.icon, title: item.title)
                    tile.translatesAutoresizingMaskIntoConstraints = false
                    tile.heightAnchor.constraint(equalToConstant: 86).isActive = true
                    tile.accessibilityIdentifier = "mode-\(item.mode.rawValue)"
                    tile.addAction(UIAction { [weak self] _ in
                        guard let self = self else { return }
                        self.currentMode = item.mode
                        self.updateModeSelection()
                        self.delegate?.inputModePanel(self, didSelectMode: item.mode)
                    }, for: .touchUpInside)
                    modeTiles.append(tile)
                    row.addArrangedSubview(tile)
                } else {
                    row.addArrangedSubview(UIView())
                }
            }
            modeRowsStack.addArrangedSubview(row)
        }

        NSLayoutConstraint.activate([
            modeRowsStack.topAnchor.constraint(equalTo: inputModesPage.topAnchor),
            modeRowsStack.leadingAnchor.constraint(equalTo: inputModesPage.leadingAnchor),
            modeRowsStack.trailingAnchor.constraint(equalTo: inputModesPage.trailingAnchor),

            hintLabel.topAnchor.constraint(equalTo: modeRowsStack.bottomAnchor, constant: 12),
            hintLabel.leadingAnchor.constraint(equalTo: inputModesPage.leadingAnchor),
            hintLabel.trailingAnchor.constraint(equalTo: inputModesPage.trailingAnchor),
            hintLabel.bottomAnchor.constraint(lessThanOrEqualTo: inputModesPage.bottomAnchor)
        ])
    }

    private func configureKeyboardModePage() {
        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = "键盘大小"
        titleLabel.font = .systemFont(ofSize: 14, weight: .semibold)
        titleLabel.textColor = .label

        heightValueLabel.translatesAutoresizingMaskIntoConstraints = false
        heightValueLabel.font = .systemFont(ofSize: 13, weight: .medium)
        heightValueLabel.textColor = .secondaryLabel
        heightValueLabel.textAlignment = .right

        heightSlider.translatesAutoresizingMaskIntoConstraints = false
        heightSlider.minimumValue = 330
        heightSlider.maximumValue = 480
        heightSlider.value = 366
        heightSlider.minimumTrackTintColor = .label
        heightSlider.maximumTrackTintColor = .tertiaryLabel
        heightSlider.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            let value = CGFloat(self.heightSlider.value.rounded())
            self.heightValueLabel.text = "\(Int(value))"
            self.delegate?.inputModePanel(self, didChangeKeyboardHeight: value)
        }, for: .valueChanged)

        let sizeTitleRow = UIStackView(arrangedSubviews: [titleLabel, heightValueLabel])
        sizeTitleRow.translatesAutoresizingMaskIntoConstraints = false
        sizeTitleRow.axis = .horizontal
        sizeTitleRow.alignment = .center
        sizeTitleRow.spacing = 8

        let heightHint = UILabel()
        heightHint.translatesAutoresizingMaskIntoConstraints = false
        heightHint.text = "拖动滑块，键盘高度会实时变化，下次打开会记住。"
        heightHint.font = .systemFont(ofSize: 11.5, weight: .regular)
        heightHint.textColor = .secondaryLabel
        heightHint.numberOfLines = 2

        let hideLabel = UILabel()
        hideLabel.translatesAutoresizingMaskIntoConstraints = false
        hideLabel.text = "隐藏顶部输入方式栏"
        hideLabel.font = .systemFont(ofSize: 14, weight: .medium)
        hideLabel.textColor = .label

        hideModeBarSwitch.translatesAutoresizingMaskIntoConstraints = false
        hideModeBarSwitch.onTintColor = .label
        hideModeBarSwitch.addAction(UIAction { [weak self] _ in
            guard let self = self else { return }
            self.hideModeBar = self.hideModeBarSwitch.isOn
            self.delegate?.inputModePanel(self, didChangeHideModeBar: self.hideModeBarSwitch.isOn)
        }, for: .valueChanged)

        let hideRow = UIStackView(arrangedSubviews: [hideLabel, hideModeBarSwitch])
        hideRow.translatesAutoresizingMaskIntoConstraints = false
        hideRow.axis = .horizontal
        hideRow.alignment = .center
        hideRow.spacing = 8

        let stack = UIStackView(arrangedSubviews: [sizeTitleRow, heightSlider, heightHint, hideRow])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.alignment = .fill
        stack.spacing = 8
        keyboardModePage.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: keyboardModePage.topAnchor),
            stack.leadingAnchor.constraint(equalTo: keyboardModePage.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: keyboardModePage.trailingAnchor),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: keyboardModePage.bottomAnchor),
            heightSlider.heightAnchor.constraint(equalToConstant: 28),
            hideRow.heightAnchor.constraint(equalToConstant: 34)
        ])
    }

    private func configureThemePage() {
        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = "只愿 · 黑白"
        titleLabel.font = .systemFont(ofSize: 16, weight: .semibold)
        titleLabel.textColor = .label

        let description = UILabel()
        description.translatesAutoresizingMaskIntoConstraints = false
        description.text = "键盘、面板和桌面图标统一使用黑白配色，不使用粉色。"
        description.font = .systemFont(ofSize: 12.5, weight: .regular)
        description.textColor = .secondaryLabel
        description.numberOfLines = 0

        let swatches = UIStackView()
        swatches.translatesAutoresizingMaskIntoConstraints = false
        swatches.axis = .horizontal
        swatches.spacing = 8
        for color in [UIColor.black, UIColor.white] {
            let swatch = UIView()
            swatch.translatesAutoresizingMaskIntoConstraints = false
            swatch.backgroundColor = color
            swatch.layer.cornerRadius = 18
            swatch.layer.borderWidth = 1
            swatch.layer.borderColor = UIColor.label.withAlphaComponent(0.25).cgColor
            swatch.widthAnchor.constraint(equalToConstant: 36).isActive = true
            swatch.heightAnchor.constraint(equalToConstant: 36).isActive = true
            swatches.addArrangedSubview(swatch)
        }

        let currentLabel = UILabel()
        currentLabel.translatesAutoresizingMaskIntoConstraints = false
        currentLabel.text = "当前主题 · 已启用"
        currentLabel.font = .systemFont(ofSize: 12.5, weight: .medium)
        currentLabel.textColor = .secondaryLabel

        let stack = UIStackView(arrangedSubviews: [titleLabel, description, swatches, currentLabel])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.alignment = .leading
        stack.spacing = 12
        themePage.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: themePage.topAnchor),
            stack.leadingAnchor.constraint(equalTo: themePage.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: themePage.trailingAnchor),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: themePage.bottomAnchor)
        ])
    }

    private func selectTab(_ index: Int) {
        guard index >= 0, index < tabButtons.count else { return }
        for (buttonIndex, button) in tabButtons.enumerated() {
            let selected = buttonIndex == index
            button.setTitleColor(selected ? .label : .secondaryLabel, for: .normal)
            button.titleLabel?.font = .systemFont(ofSize: 13, weight: selected ? .semibold : .medium)
            tabUnderlines[buttonIndex].backgroundColor = selected ? .label : .clear
        }
        inputModesPage.isHidden = index != 0
        keyboardModePage.isHidden = index != 1
        themePage.isHidden = index != 2
    }

    private func updateModeSelection() {
        for tile in modeTiles {
            tile.isPicked = tile.accessibilityIdentifier == "mode-\(currentMode.rawValue)"
        }
    }
}

private final class ModeTileControl: UIControl {
    private let iconBox = UIView()
    private let iconLabel = UILabel()
    private let titleLabel = UILabel()

    var isPicked = false {
        didSet {
            iconBox.layer.borderWidth = isPicked ? 1.8 : 1
            iconBox.layer.borderColor = (isPicked ? UIColor.label : UIColor.tertiaryLabel).cgColor
            iconBox.backgroundColor = isPicked ? .tertiarySystemFill : .clear
            titleLabel.font = .systemFont(ofSize: 12, weight: isPicked ? .semibold : .regular)
        }
    }

    init(icon: String, title: String) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        accessibilityLabel = title

        iconBox.translatesAutoresizingMaskIntoConstraints = false
        iconBox.backgroundColor = .clear
        iconBox.layer.cornerRadius = 9
        iconBox.layer.borderWidth = 1
        iconBox.layer.borderColor = UIColor.tertiaryLabel.cgColor
        addSubview(iconBox)

        iconLabel.translatesAutoresizingMaskIntoConstraints = false
        iconLabel.text = icon
        iconLabel.font = .systemFont(ofSize: 19, weight: .medium)
        iconLabel.textColor = .label
        iconLabel.textAlignment = .center
        iconLabel.adjustsFontSizeToFitWidth = true
        iconLabel.minimumScaleFactor = 0.7
        iconBox.addSubview(iconLabel)

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = title
        titleLabel.font = .systemFont(ofSize: 12, weight: .regular)
        titleLabel.textColor = .label
        titleLabel.textAlignment = .center
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.75
        addSubview(titleLabel)

        NSLayoutConstraint.activate([
            iconBox.topAnchor.constraint(equalTo: topAnchor, constant: 4),
            iconBox.centerXAnchor.constraint(equalTo: centerXAnchor),
            iconBox.widthAnchor.constraint(equalToConstant: 46),
            iconBox.heightAnchor.constraint(equalToConstant: 46),

            iconLabel.centerXAnchor.constraint(equalTo: iconBox.centerXAnchor),
            iconLabel.centerYAnchor.constraint(equalTo: iconBox.centerYAnchor),
            iconLabel.leadingAnchor.constraint(greaterThanOrEqualTo: iconBox.leadingAnchor, constant: 4),
            iconLabel.trailingAnchor.constraint(lessThanOrEqualTo: iconBox.trailingAnchor, constant: -4),

            titleLabel.topAnchor.constraint(equalTo: iconBox.bottomAnchor, constant: 6),
            titleLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 2),
            titleLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -2),
            titleLabel.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
