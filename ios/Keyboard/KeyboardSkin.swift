import UIKit

struct KeyboardSkin {
    let key: String
    let name: String
    let accent: UIColor
    let accentText: UIColor
    let background: UIColor
    let keyBackground: UIColor
    let controlBackground: UIColor
    let text: UIColor
    let secondaryText: UIColor

    static let mono = KeyboardSkin(
        key: "mono",
        name: "黑白",
        accent: .label,
        accentText: .systemBackground,
        background: .systemBackground,
        keyBackground: .secondarySystemFill,
        controlBackground: .tertiarySystemFill,
        text: .label,
        secondaryText: .secondaryLabel
    )

    static let all: [KeyboardSkin] = [
        .mono,
        KeyboardSkin(
            key: "mint",
            name: "薄荷",
            accent: dynamic(light: 0x2F8B72, dark: 0x5BC6A7),
            accentText: dynamic(light: 0xFFFFFF, dark: 0x0E1B17),
            background: dynamic(light: 0xEAF7F2, dark: 0x0E1B17),
            keyBackground: dynamic(light: 0xFFFFFF, dark: 0x1B2B25),
            controlBackground: dynamic(light: 0xD5EEE5, dark: 0x243A31),
            text: dynamic(light: 0x173A30, dark: 0xE8F5F0),
            secondaryText: dynamic(light: 0x5A7A71, dark: 0x9DB5AD)
        ),
        KeyboardSkin(
            key: "mistblue",
            name: "雾蓝",
            accent: dynamic(light: 0x3F6DB0, dark: 0x7FAEFF),
            accentText: dynamic(light: 0xFFFFFF, dark: 0x0B1B33),
            background: dynamic(light: 0xEEF5FF, dark: 0x0F1A2B),
            keyBackground: dynamic(light: 0xFFFFFF, dark: 0x1B2A40),
            controlBackground: dynamic(light: 0xD8E7FC, dark: 0x253856),
            text: dynamic(light: 0x1C2D48, dark: 0xEAF1FF),
            secondaryText: dynamic(light: 0x5B6E8B, dark: 0xA7B7CE)
        ),
        KeyboardSkin(
            key: "cream",
            name: "奶油",
            accent: dynamic(light: 0xC1872E, dark: 0xE5B45E),
            accentText: dynamic(light: 0xFFFFFF, dark: 0x2A1C06),
            background: dynamic(light: 0xFFF8EA, dark: 0x1E180F),
            keyBackground: dynamic(light: 0xFFFFFF, dark: 0x2C2418),
            controlBackground: dynamic(light: 0xF0E2C7, dark: 0x3B3020),
            text: dynamic(light: 0x3F3220, dark: 0xF4E8D2),
            secondaryText: dynamic(light: 0x7D6B4D, dark: 0xC3B08F)
        ),
        KeyboardSkin(
            key: "taro",
            name: "香芋",
            accent: dynamic(light: 0x7857B4, dark: 0xA98BEA),
            accentText: dynamic(light: 0xFFFFFF, dark: 0x1D1430),
            background: dynamic(light: 0xF5F0FF, dark: 0x171223),
            keyBackground: dynamic(light: 0xFFFFFF, dark: 0x251D36),
            controlBackground: dynamic(light: 0xE6DDFA, dark: 0x332846),
            text: dynamic(light: 0x2F2448, dark: 0xEFE8FF),
            secondaryText: dynamic(light: 0x71648B, dark: 0xB6A9CC)
        ),
        KeyboardSkin(
            key: "sunset",
            name: "落日",
            accent: dynamic(light: 0xCC5D18, dark: 0xFF9560),
            accentText: dynamic(light: 0xFFFFFF, dark: 0x2D1406),
            background: dynamic(light: 0xFFF2E6, dark: 0x1F150E),
            keyBackground: dynamic(light: 0xFFFFFF, dark: 0x2F2117),
            controlBackground: dynamic(light: 0xFFDFC2, dark: 0x422E20),
            text: dynamic(light: 0x422A18, dark: 0xFFE9D9),
            secondaryText: dynamic(light: 0x896247, dark: 0xC7A88F)
        ),
        KeyboardSkin(
            key: "ink",
            name: "墨黑",
            accent: .init(white: 0.96, alpha: 1),
            accentText: .init(white: 0.07, alpha: 1),
            background: .init(white: 0.05, alpha: 1),
            keyBackground: .init(white: 0.14, alpha: 1),
            controlBackground: .init(white: 0.20, alpha: 1),
            text: .init(white: 0.96, alpha: 1),
            secondaryText: .init(white: 0.66, alpha: 1)
        )
    ]

    static func skin(for key: String) -> KeyboardSkin {
        all.first(where: { $0.key == key }) ?? .mono
    }

    private static func dynamic(light: UInt32, dark: UInt32) -> UIColor {
        UIColor { traits in
            color(traits.userInterfaceStyle == .dark ? dark : light)
        }
    }

    private static func color(_ hex: UInt32) -> UIColor {
        UIColor(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
