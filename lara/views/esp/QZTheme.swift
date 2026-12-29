//
//  QZTheme.swift
//  轻舟视界 · 视觉主题与通用组件（作者：轻舟 QQ 3897925219）
//

import SwiftUI
import UIKit


// MARK: - 语言（跟随系统 / 中文 / English）
private let QZEN: [String: String] = [
    "绘制": "Draw", "性能": "Perf", "防检": "Guard", "后台": "Bg", "系统": "System",
    "绘制模块": "ESP", "性能模块": "Performance", "防检模块": "Anti-Detect", "后台模块": "Background",
    "系统 · 支持": "System", "屏内预览": "Preview", "模块": "Modules",
    "一键开启": "Start", "停止外挂": "Stop", "注入内核中…": "Injecting…",
    "方框": "Square", "四角": "Corners", "圆角": "Round",
    "荧光绿": "Green", "冰蓝": "Ice", "电紫": "Violet", "琥珀": "Amber",
    "实线": "Line", "霓虹": "Neon", "玻璃": "Glass", "双线": "Double", "细线": "Thin", "分段": "Seg",
    "显示自己": "Self", "只画敌人": "Enemies", "名字": "Name", "血条": "HP", "距离": "Dist",
    "框样式": "Box style", "主题色": "Theme", "框材质": "Box material", "血条材质": "HP material",
    "线宽": "Width", "透明度": "Opacity", "射线": "Ray", "血条位置": "HP pos", "文字位置": "Label pos",
    "文字样式": "Text style", "文字颜色": "Text color", "队伍样式": "Team style", "字号": "Size",
    "下方": "Bottom", "左侧": "Left", "头顶": "Above", "脚下": "Below", "一行": "One line", "两行": "Two lines",
    "关": "Off", "文字": "Text", "色点": "Dot", "普通": "Normal", "数字": "Number",
    "白": "White", "黄": "Yellow", "红": "Red", "主题": "Theme", "绿": "Green",
    "距离上限": "Max dist", "血量百分比": "HP %", "解锁数字": "Unlock code",
    "伪装成计算器": "Calculator disguise", "隐藏进程名": "Hide process name",
    "背景模板": "Background", "语言": "Language", "跟随系统": "System", "中文": "中文", "深空": "Deep space", "液态玻璃": "Liquid glass", "照片": "Photo",
]

func qzT(_ s: String) -> String {
    let m = UserDefaults.standard.object(forKey: "qcLang") == nil ? 0 : UserDefaults.standard.integer(forKey: "qcLang")
    var en: Bool
    if m == 2 { en = true }
    else if m == 1 { en = false }
    else { en = !(Locale.preferredLanguages.first ?? "zh").lowercased().hasPrefix("zh") }
    if !en { return s }
    return QZEN[s] ?? s
}

enum QZ {
    static let bgTop    = Color(red: 0.035, green: 0.055, blue: 0.085)
    static let bgBottom = Color(red: 0.008, green: 0.014, blue: 0.024)
    static let neon     = Color(red: 0.20,  green: 0.97,  blue: 0.72)
    static let cyan     = Color(red: 0.14,  green: 0.76,  blue: 1.00)
    static let violet   = Color(red: 0.64,  green: 0.48,  blue: 1.00)
    static let amber    = Color(red: 1.00,  green: 0.70,  blue: 0.26)
    static let danger   = Color(red: 1.00,  green: 0.32,  blue: 0.38)
    static let text     = Color.white.opacity(0.95)
    static let dim      = Color.white.opacity(0.55)
    static let faint    = Color.white.opacity(0.30)

    static let themeNames = ["荧光绿", "冰蓝", "电紫", "琥珀"]

    static func accent(_ theme: Int) -> Color {
        switch theme {
        case 1: return cyan
        case 2: return violet
        case 3: return amber
        default: return neon
        }
    }
}

/// 整页背景：深色渐变 + 两团霓虹光晕。
struct QZBackground: View {
    var tint: Color = QZ.neon
    @AppStorage("qcBgTheme") private var bgTheme = 2

    var body: some View {
        ZStack {
            Color(red: 0.045, green: 0.048, blue: 0.056)
            if bgTheme == 1 {
                Circle().fill(QZ.cyan.opacity(0.14)).frame(width: 340, height: 340).blur(radius: 120).offset(x: -130, y: -280)
                Circle().fill(QZ.violet.opacity(0.14)).frame(width: 380, height: 380).blur(radius: 130).offset(x: 150, y: 320)
            } else if bgTheme == 2 {
                Circle().fill(QZ.cyan.opacity(0.18)).frame(width: 300, height: 300).blur(radius: 110).offset(x: -120, y: -300)
                Circle().fill(QZ.neon.opacity(0.12)).frame(width: 340, height: 340).blur(radius: 120).offset(x: 140, y: 330)
            } else if bgTheme == 3 {
                if let ui = UIImage(contentsOfFile: QZBackground.bgPhotoPath()) {
                    Image(uiImage: ui).resizable().scaledToFill().blur(radius: 18).opacity(0.55)
                }
            }
            LinearGradient(colors: [Color.white.opacity(0.03), Color.clear], startPoint: .top, endPoint: .center)
        }
        .ignoresSafeArea()
    }

    static func bgPhotoPath() -> String {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("bg.jpg").path
    }
}

/// 卡片容器：半透明玻璃块 + 顶部小标题。
struct QZPanel<Content: View>: View {
    private let title: String?
    private let icon: String?
    private let tint: Color
    private let content: () -> Content

    init(_ title: String? = nil, icon: String? = nil, tint: Color = QZ.neon, @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.icon = icon
        self.tint = tint
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title {
                HStack(spacing: 7) {
                    if let icon {
                        Image(systemName: icon)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(tint)
                    }
                    Text(qzT(title))
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(QZ.faint)
                    Spacer()
                }
            }
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.035))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.07), lineWidth: 1)
                )
        )
    }
}

/// 霓虹开关。
struct QZSwitch: ToggleStyle {
    var tint: Color = QZ.neon

    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(spacing: 10) {
                configuration.label
                Spacer(minLength: 8)
                ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                    Capsule()
                        .fill(configuration.isOn ? tint.opacity(0.20) : Color.white.opacity(0.06))
                        .overlay(
                            Capsule().strokeBorder(
                                configuration.isOn ? tint.opacity(0.85) : Color.white.opacity(0.14),
                                lineWidth: 1
                            )
                        )
                        .frame(width: 52, height: 30)
                    Circle()
                        .fill(configuration.isOn ? tint : Color.white.opacity(0.45))
                        .frame(width: 24, height: 24)
                        .padding(3)
                        .shadow(color: configuration.isOn ? tint.opacity(0.75) : .clear, radius: 8)
                }
                .animation(.easeInOut(duration: 0.16), value: configuration.isOn)
            }
        }
        .buttonStyle(.plain)
    }
}

/// 带灰色小字说明的开关行。
struct QZToggleRow: View {
    let title: String
    let note: String?
    @Binding var isOn: Bool
    var tint: Color = QZ.neon

    init(_ title: String, note: String? = nil, isOn: Binding<Bool>, tint: Color = QZ.neon) {
        self.title = title
        self.note = note
        self._isOn = isOn
        self.tint = tint
    }

    var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(QZ.text)
                if let note, !note.isEmpty {
                    Text(note)
                        .font(.system(size: 11))
                        .foregroundColor(QZ.dim)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .toggleStyle(QZSwitch(tint: tint))
    }
}

/// 主按钮样式：霓虹填充 + 发光。
struct QZPrimaryButtonStyle: ButtonStyle {
    var tint: Color = QZ.neon

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .bold))
            .foregroundColor(Color.black.opacity(0.92))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(tint)
            )
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

/// 次级按钮样式：深色 + 细描边。
struct QZGhostButtonStyle: ButtonStyle {
    var tint: Color = QZ.dim

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundColor(tint)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.white.opacity(configuration.isPressed ? 0.10 : 0.045))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
                    )
            )
    }
}

/// 分段选择条。
struct QZSegmented: View {
    let options: [String]
    @Binding var index: Int
    var tint: Color = QZ.neon

    var body: some View {
        HStack(spacing: 6) {
            ForEach(options.indices, id: \.self) { i in
                Button {
                    index = i
                } label: {
                    Text(options[i])
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundColor(index == i ? Color.black.opacity(0.9) : QZ.dim)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(index == i ? tint : Color.white.opacity(0.045))
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// 数值滑条。
struct QZSliderRow: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    var step: Double = 1
    var tint: Color = QZ.neon
    let display: (Double) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(QZ.text)
                Spacer()
                Text(display(value))
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .foregroundColor(tint)
            }
            Slider(value: $value, in: range, step: step)
                .tint(tint)
        }
    }
}

/// 数据小格：标签 + 等宽数值。
struct QZStatTile: View {
    let label: String
    let value: String
    var tint: Color = QZ.neon

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(QZ.faint)
            Text(value)
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundColor(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white.opacity(0.04))
        )
    }
}

/// 状态圆点。
struct QZDot: View {
    var color: Color
    var size: CGFloat = 8

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .shadow(color: color.opacity(0.8), radius: 6)
    }
}

/// 小标签胶囊。
struct QZTag: View {
    let text: String
    var color: Color = QZ.neon

    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .bold, design: .rounded))
            .foregroundColor(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                Capsule().fill(color.opacity(0.14))
                    .overlay(Capsule().strokeBorder(color.opacity(0.42), lineWidth: 0.8))
            )
    }
}
