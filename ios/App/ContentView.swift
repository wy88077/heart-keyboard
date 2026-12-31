import SwiftUI
import UIKit

private enum Brand {
    static let rose = Color(uiColor: .label)
    static let coral = Color(uiColor: .secondaryLabel)
    static let gradient = LinearGradient(
        colors: [rose, coral],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

struct ContentView: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            background.ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    hero
                    setupCard
                    usageCard
                    privacyCard
                    footer
                }
                .frame(maxWidth: 540, alignment: .leading)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 36)
            }
        }
        .tint(Brand.rose)
    }

    private var background: some View {
        ZStack {
            LinearGradient(
                colors: colorScheme == .dark
                    ? [Color(red: 0.06, green: 0.06, blue: 0.06), Color(red: 0.11, green: 0.11, blue: 0.11)]
                    : [Color(red: 0.98, green: 0.98, blue: 0.98), Color(red: 0.93, green: 0.93, blue: 0.93)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Circle()
                .fill(Brand.rose.opacity(colorScheme == .dark ? 0.10 : 0.08))
                .frame(width: 280, height: 280)
                .blur(radius: 45)
                .offset(x: 150, y: -260)
            Circle()
                .fill(Brand.coral.opacity(colorScheme == .dark ? 0.10 : 0.08))
                .frame(width: 250, height: 250)
                .blur(radius: 50)
                .offset(x: -160, y: 370)
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image("BrandIcon")
                .resizable()
                .scaledToFill()
                .frame(width: 54, height: 54)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .shadow(color: Color.black.opacity(0.20), radius: 12, x: 0, y: 8)

            VStack(alignment: .leading, spacing: 3) {
            Text("只愿")
                    .font(.system(size: 21, weight: .bold))
                    .foregroundStyle(.primary)
                Text("只给重要的人，认真回消息")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            HStack(spacing: 6) {
                Circle()
                    .fill(Color(uiColor: .secondaryLabel))
                    .frame(width: 7, height: 7)
                Text("黑白主题 · AI可选")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(.thinMaterial, in: Capsule())
            .overlay(Capsule().strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("把她说的话，\n变成有温度的回复")
                .font(.system(size: 31, weight: .heavy))
                .lineSpacing(4)
                .foregroundStyle(.primary)

                    Text("复制她的话，在只愿的「帮你回」里粘贴，选个风格，再挑一条最像你会说的。")
                .font(.system(size: 14, weight: .regular))
                .lineSpacing(3)
                .foregroundStyle(.secondary)
        }
        .padding(.top, 4)
    }

    private var setupCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 15) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("先开启键盘")
                        .font(.system(size: 18, weight: .bold))
                    Text("只需设置一次，之后聊天时随时切换。")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                }

                StepRow(
                    number: 1,
                    title: "加进键盘列表",
                    detail: "设置 → 通用 → 键盘 → 键盘 → 添加新键盘 → 选择「只愿」。"
                )
                StepRow(
                    number: 2,
                    title: "打开完全访问",
                    detail: "点进「只愿」，打开「允许完全访问」。它用于读取剪贴板、识别截图、联网 AI 和保存 Key。"
                )
                StepRow(
                    number: 3,
                    title: "聊天时切换过来",
                    detail: "在聊天输入框里长按地球图标，选择「只愿」。"
                )

                Button(action: openSettings) {
                    Label("打开系统设置", systemImage: "gearshape.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color(uiColor: .systemBackground))
                .background(Brand.gradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .shadow(color: Color.black.opacity(0.18), radius: 12, x: 0, y: 7)

                Text("按钮会打开设置首页，再按上面的路径进入键盘列表。")
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private var usageCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                Text("在聊天里怎么用")
                    .font(.system(size: 18, weight: .bold))

                UsageRow(icon: "doc.on.clipboard", title: "复制她的话", detail: "微信、QQ 或短信里，长按消息 → 复制。")
                UsageRow(icon: "arrow.down.to.line", title: "在「帮你回」里粘贴", detail: "点粘贴卡片读取剪贴板，或用「截图回复」识别聊天截图。")
                UsageRow(icon: "sparkles", title: "选个风格，挑一条", detail: "高情商、自然表达、幽默、甜言蜜语等；每个风格都会出多条。")
                UsageRow(icon: "arrow.up.to.line", title: "点一下填入输入框", detail: "点候选就会进入聊天框；也可以切到「帮润色」或「输入法」。")

                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "info.circle.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(Brand.rose)
                    Text("第一次粘贴或截图时如果系统弹出「允许粘贴」，请点允许。密码和支付输入框会自动切回系统键盘，这是苹果的限制。")
                        .font(.system(size: 12))
                        .lineSpacing(2)
                        .foregroundStyle(.secondary)
                }
                .padding(11)
                .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }

    private var privacyCard: some View {
        Card {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 22))
                    .foregroundStyle(Brand.rose)
                    .frame(width: 28)

                VStack(alignment: .leading, spacing: 5) {
                    Text("本地模式不上传，AI 模式会联网")
                        .font(.system(size: 16, weight: .bold))
                    Text("关掉 AI 回复时，内容全部由键盘内置规则在本地生成，不联网。开启 AI 回复后，她的话会发给 DeepSeek 付费接口、智谱免费模型或免费备用 AI 接口来生成回复；可以在键盘齿轮里随时关闭 AI。")
                        .font(.system(size: 12.5))
                        .lineSpacing(3)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var footer: some View {
        VStack(spacing: 5) {
            Text("只愿 · 1.0")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
            Text("只为你一个人做的输入法")
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else {
            return
        }
        UIApplication.shared.open(url)
    }
}

private struct Card<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.07), radius: 14, x: 0, y: 8)
    }
}

private struct StepRow: View {
    let number: Int
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 11) {
            Text("\(number)")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Color(uiColor: .systemBackground))
                .frame(width: 25, height: 25)
                .background(Brand.gradient, in: Circle())

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary)
                Text(detail)
                    .font(.system(size: 12.5))
                    .lineSpacing(2.5)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private struct UsageRow: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 11) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Brand.rose)
                .frame(width: 28, height: 28)
                .background(Brand.rose.opacity(0.10), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                Text(detail)
                    .font(.system(size: 12))
                    .lineSpacing(2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
