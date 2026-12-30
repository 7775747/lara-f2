//
//  QZRootView.swift
//  轻舟视界 · 底部四个页面
//

import SwiftUI
import UIKit
import Combine
import Darwin
import QuartzCore


// MARK: - 新界面（YD-Pro 风格 · 一个开关 + 四个页面）

enum QZPage {
    case home, draw, loot, settings, preview, diag
}

enum VK {
    static let accent = Color(red: 0.68, green: 0.55, blue: 1.0)
    static let dim = Color.white.opacity(0.55)
    static let faint = Color.white.opacity(0.30)
}

struct QZRootView: View {
    @EnvironmentObject private var mgr: laramgr
    @StateObject private var eng = QZCheatEngine()
    @State private var page: QZPage = .home
    @State private var showAbout = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.13, green: 0.09, blue: 0.27),
                                    Color(red: 0.05, green: 0.04, blue: 0.11)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
            switch page {
            case .home:
                QZHomePage(eng: eng, page: $page, showAbout: $showAbout)
            case .draw:
                QZSubPage(title: "绘制功能", page: $page) { QZDrawOptions(eng: eng) }
            case .loot:
                QZSubPage(title: "物资功能", page: $page) { QZLootOptions() }
            case .settings:
                QZSubPage(title: "绘图设置", page: $page) { QZDrawSettings() }
            case .preview:
                QZSubPage(title: "绘制预览", page: $page) { QZPreview(eng: eng) }
            case .diag:
                QZSubPage(title: "设置 · 状态", page: $page) { QZDiagPage(eng: eng, page: $page) }
            }
        }
        .onChange(of: mgr.dsready) { ok in
            if ok { eng.onKernelReady() }
        }
        .onAppear { QZNotifier.shared.setup() }
        .sheet(isPresented: $showAbout) { QZAboutSheet() }
    }
}

struct QZSubPage<Content: View>: View {
    let title: String
    @Binding var page: QZPage
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                HStack {
                    Button { page = .home } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 38, height: 38)
                            .background(Circle().fill(Color.white.opacity(0.08)))
                    }
                    Spacer()
                }
                Text(title).font(.system(size: 18, weight: .bold)).foregroundColor(.white)
            }
            .padding(.horizontal, 16).padding(.top, 6)
            ScrollView(showsIndicators: false) {
                content().padding(.horizontal, 16).padding(.top, 10).padding(.bottom, 40)
            }
        }
    }
}

struct QZHomePage: View {
    @ObservedObject var eng: QZCheatEngine
    @Binding var page: QZPage
    @Binding var showAbout: Bool

    private var ver: String {
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "6.9"
    }
    private var model: String {
        var sz = 0
        sysctlbyname("hw.machine", nil, &sz, nil, 0)
        if sz <= 0 { return "iPhone" }
        var b = [CChar](repeating: 0, count: sz + 1)
        sysctlbyname("hw.machine", &b, &sz, nil, 0)
        return String(cString: b)
    }
    private var udid: String {
        UIDevice.current.identifierForVendor?.uuidString ?? "—"
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 12) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("Van-内核").font(.system(size: 24, weight: .heavy)).foregroundColor(.white)
                    Text("v\(ver)").font(.system(size: 12, weight: .semibold)).foregroundColor(VK.dim)
                    Spacer()
                    Button { page = .diag } label: {
                        Image(systemName: "gearshape.fill").font(.system(size: 15, weight: .semibold))
                            .foregroundColor(.white).frame(width: 34, height: 34)
                            .background(Circle().fill(Color.white.opacity(0.10)))
                    }
                    Button { showAbout = true } label: {
                        Image(systemName: "questionmark").font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white).frame(width: 34, height: 34)
                            .background(Circle().fill(Color.white.opacity(0.10)))
                    }
                }
                .padding(.top, 6)

                VKCard(title: "设备信息") {
                    VStack(spacing: 8) {
                        VKInfoRow("系统", "iOS \(UIDevice.current.systemVersion)")
                        VKInfoRow("UDID", udid)
                        VKInfoRow("设备型号", model)
                    }
                }

                HStack(spacing: 10) {
                    Button {
                        if eng.phase == .idle { eng.start() }
                        _ = launch_app("com.tencent.tmgp.pubgmhd")
                    } label: {
                        Text("打开游戏").font(.system(size: 16, weight: .bold)).foregroundColor(.black)
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white))
                    }
                    .buttonStyle(.plain)
                    Button {
                        if eng.phase == .idle { eng.start() } else { eng.safeDisconnect() }
                    } label: {
                        Text(eng.phase == .idle ? "开启绘制" : (eng.phase == .injecting ? "注入中…" : "关闭绘制"))
                            .font(.system(size: 16, weight: .bold)).foregroundColor(.black)
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white))
                    }
                    .buttonStyle(.plain)
                }

                Text("状态：\(eng.status) · 命中 \(eng.hitCount)")
                    .font(.system(size: 11)).foregroundColor(VK.dim)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Button {
                    eng.startJSOverlay()
                } label: {
                    Text(eng.jsStarted ? "悬浮绘制：已开启 ✓" : "启动悬浮绘制（SpringBoard 悬浮窗）")
                        .font(.system(size: 14, weight: .bold)).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white.opacity(0.12)))
                }
                .buttonStyle(.plain)

                VKMenuRow(icon: "scope", title: "绘制功能", sub: "名字 / 血条 / 距离 / 队标 / 预警 / 射线") { page = .draw }
                VKMenuRow(icon: "shippingbox.fill", title: "物资功能", sub: "还在做") { page = .loot }
                VKMenuRow(icon: "slider.horizontal.3", title: "绘图设置", sub: "框样式 / 颜色 / 线宽 / 帧率") { page = .settings }
                VKMenuRow(icon: "viewfinder", title: "绘制预览", sub: "App 内预览") { page = .preview }

                VKCard(title: "关于") {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Van-内核 · 和平精英 绘制")
                        Text("内核读写：ANE F2 → socket 载体")
                        Text("支持 iOS 27.0 – 27.2.1（未越狱）")
                        Text("© 2026 Van 工作室 · 保留所有权利。")
                    }
                    .font(.system(size: 11)).foregroundColor(VK.dim)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button { eng.safeDisconnect() } label: {
                    Text("安全退出（还原 socket）").font(.system(size: 12)).foregroundColor(VK.faint)
                }
                .padding(.top, 6)
            }
            .padding(.horizontal, 16).padding(.top, 10).padding(.bottom, 30)
        }
    }
}

struct VKCard<Content: View>: View {
    var title: String? = nil
    @ViewBuilder var content: () -> Content
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let title = title {
                Text(title).font(.system(size: 12, weight: .semibold)).foregroundColor(.white.opacity(0.6))
            }
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.07)))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.white.opacity(0.08), lineWidth: 1))
    }
}

struct VKInfoRow: View {
    let k: String
    let v: String
    init(_ k: String, _ v: String) { self.k = k; self.v = v }
    var body: some View {
        HStack(spacing: 8) {
            Text(k).font(.system(size: 13)).foregroundColor(.white.opacity(0.62))
            Spacer(minLength: 12)
            Text(v).font(.system(size: 13, weight: .medium)).foregroundColor(.white.opacity(0.9))
                .lineLimit(1).truncationMode(.middle)
        }
    }
}

struct VKMenuRow: View {
    let icon: String
    let title: String
    let sub: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon).font(.system(size: 15, weight: .semibold)).foregroundColor(VK.accent)
                    .frame(width: 34, height: 34).background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.08)))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 15, weight: .semibold)).foregroundColor(.white)
                    Text(sub).font(.system(size: 11)).foregroundColor(VK.dim)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundColor(VK.faint)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.07)))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.white.opacity(0.08), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

struct VKToggleRow: View {
    let title: String
    @Binding var isOn: Bool
    var body: some View {
        HStack {
            Text(title).font(.system(size: 14, weight: .medium)).foregroundColor(.white.opacity(0.9))
            Spacer()
            Toggle("", isOn: $isOn).labelsHidden().tint(VK.accent)
        }
    }
}

struct VKChips: View {
    let items: [(String, Int)]
    @Binding var sel: Int
    var body: some View {
        HStack(spacing: 6) {
            ForEach(items, id: \.1) { it in
                Button { sel = it.1 } label: {
                    Text(it.0).font(.system(size: 12, weight: .semibold))
                        .foregroundColor(sel == it.1 ? .black : .white.opacity(0.65))
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(sel == it.1 ? VK.accent : Color.white.opacity(0.07)))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

func vkColor(_ i: Int) -> Color {
    switch i {
    case 0: return Color(red: 1.0, green: 0.28, blue: 0.28)
    case 1: return Color(red: 0.35, green: 1.0, blue: 0.45)
    case 2: return Color(red: 1.0, green: 0.85, blue: 0.25)
    case 3: return Color(red: 0.45, green: 0.75, blue: 1.0)
    case 4: return Color(red: 0.80, green: 0.60, blue: 1.0)
    default: return .white
    }
}

struct QZDrawOptions: View {
    @ObservedObject var eng: QZCheatEngine
    @AppStorage("qcShowBox") private var showBox = true
    @AppStorage("qcShowName") private var showName = true
    @AppStorage("qcShowHP") private var showHP = true
    @AppStorage("qcShowDist") private var showDist = true
    @AppStorage("qcShowTeam") private var showTeam = true
    @AppStorage("qcWarn") private var showWarn = false
    @AppStorage("qcRay") private var showRay = false
    @AppStorage("qcMaxDist") private var maxDist = 0.0

    private var distSel: Binding<Int> {
        Binding(get: { Int(maxDist) }, set: { maxDist = Double($0) })
    }

    var body: some View {
        VStack(spacing: 12) {
            VKCard(title: "显示内容") {
                VStack(spacing: 12) {
                    VKToggleRow(title: "方框", isOn: $showBox)
                    VKToggleRow(title: "名字", isOn: $showName)
                    VKToggleRow(title: "血条", isOn: $showHP)
                    VKToggleRow(title: "距离", isOn: $showDist)
                    VKToggleRow(title: "队标", isOn: $showTeam)
                    VKToggleRow(title: "预警（360° 环绕）", isOn: $showWarn)
                    VKToggleRow(title: "射线", isOn: $showRay)
                }
            }
            VKCard(title: "距离上限") {
                VKChips(items: [("不限", 0), ("100m", 100), ("200m", 200), ("400m", 400), ("800m", 800)], sel: distSel)
            }
        }
    }
}

struct QZLootOptions: View {
    var body: some View {
        VKCard {
            VStack(spacing: 8) {
                Image(systemName: "shippingbox").font(.system(size: 30)).foregroundColor(VK.faint)
                Text("物资绘制还没做").font(.system(size: 15, weight: .semibold)).foregroundColor(.white)
                Text("先把人物框做稳，再做物资").font(.system(size: 12)).foregroundColor(VK.dim)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 20)
        }
    }
}

struct QZColorChips: View {
    @Binding var sel: Int
    var body: some View {
        HStack(spacing: 10) {
            ForEach(0..<5, id: \.self) { i in
                Button { sel = i } label: {
                    Circle().fill(vkColor(i)).frame(width: 24, height: 24)
                        .overlay(Circle().stroke(Color.white, lineWidth: sel == i ? 2 : 0.5))
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
    }
}

struct QZSlider: View {
    let label: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    var mul: Double = 1
    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Text(label).font(.system(size: 13)).foregroundColor(.white.opacity(0.9))
                Spacer()
                Text(String(format: "%.0f", value * mul)).font(.system(size: 12, design: .monospaced)).foregroundColor(VK.dim)
            }
            Slider(value: $value, in: range).accentColor(VK.accent)
        }
    }
}

struct QZSampleRow<Content: View>: View {
    let labels: [String]
    let sel: Int
    @ViewBuilder var content: (Int) -> Content
    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<labels.count, id: \.self) { i in
                VStack(spacing: 3) {
                    content(i)
                    Text(labels[i]).font(.system(size: 10)).foregroundColor(VK.dim)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(sel == i ? Color.white.opacity(0.12) : Color.clear))
            }
        }
    }
}

struct QZSampleBox: View {
    let styleIdx: Int
    @AppStorage("qcTheme") private var theme = 0
    @AppStorage("qcOutline") private var boxOutline = true
    @AppStorage("qcLineW") private var lineW = 1.6
    @AppStorage("qcOpacity") private var opacity = 1.0

    var body: some View {
        Canvas { ctx, sz in
            let lw = CGFloat(max(1.0, min(3.0, lineW)))
            let alpha = max(0.25, min(1.0, opacity))
            let r = CGRect(x: 13, y: 9, width: sz.width - 26, height: sz.height - 18)
            let col: Color
            switch theme {
            case 0: col = Color(red: 0.45, green: 1.0, blue: 0.45)
            case 1: col = Color(red: 0.40, green: 0.80, blue: 1.0)
            case 2: col = Color(red: 0.70, green: 0.50, blue: 1.0)
            default: col = Color(red: 1.0, green: 0.75, blue: 0.25)
            }
            let p: Path
            if styleIdx == 1 {
                var q = Path()
                let L = max(4.0, min(r.width, r.height) * 0.28)
                q.move(to: CGPoint(x: r.minX, y: r.minY + L)); q.addLine(to: CGPoint(x: r.minX, y: r.minY)); q.addLine(to: CGPoint(x: r.minX + L, y: r.minY))
                q.move(to: CGPoint(x: r.maxX - L, y: r.minY)); q.addLine(to: CGPoint(x: r.maxX, y: r.minY)); q.addLine(to: CGPoint(x: r.maxX, y: r.minY + L))
                q.move(to: CGPoint(x: r.maxX, y: r.maxY - L)); q.addLine(to: CGPoint(x: r.maxX, y: r.maxY)); q.addLine(to: CGPoint(x: r.maxX - L, y: r.maxY))
                q.move(to: CGPoint(x: r.minX + L, y: r.maxY)); q.addLine(to: CGPoint(x: r.minX, y: r.maxY)); q.addLine(to: CGPoint(x: r.minX, y: r.maxY - L))
                p = q
            } else {
                p = RoundedRectangle(cornerRadius: styleIdx == 2 ? 6 : 0, style: .continuous).path(in: r)
            }
            if boxOutline { ctx.stroke(p, with: .color(Color.black.opacity(0.55)), lineWidth: lw + 2) }
            ctx.stroke(p, with: .color(col.opacity(alpha)), lineWidth: lw)
        }
        .frame(width: 62, height: 52)
    }
}

struct QZSampleHp: View {
    let styleIdx: Int
    @AppStorage("qcHpColor") private var hpColorIdx = 0
    @AppStorage("qcHpThick") private var hpThick = 3.0
    @AppStorage("qcHpAlpha") private var hpAlpha = 1.0

    var body: some View {
        Canvas { ctx, sz in
            let t = CGFloat(max(2.0, min(8.0, hpThick)))
            let hpc = vkColor(hpColorIdx).opacity(max(0.2, min(1.0, hpAlpha)))
            let f = 0.72
            let pct = Int((f * 100).rounded())
            if styleIdx == 0 {
                let tx = Text("\(pct)%").font(.system(size: 12, weight: .heavy)).foregroundColor(.white)
                ctx.draw(tx, at: CGPoint(x: sz.width / 2, y: sz.height / 2), anchor: .center)
            } else if styleIdx == 1 {
                let d = max(22.0, t * 7.0)
                let center = CGPoint(x: sz.width / 2, y: sz.height / 2)
                var bg = Path(); bg.addArc(center: center, radius: d / 2, startAngle: .degrees(-90), endAngle: .degrees(270), clockwise: false)
                ctx.stroke(bg, with: .color(Color.black.opacity(0.5)), lineWidth: t + 2)
                ctx.stroke(bg, with: .color(Color.white.opacity(0.25)), lineWidth: 1)
                var prog = Path(); prog.addArc(center: center, radius: d / 2, startAngle: .degrees(-90), endAngle: .degrees(-90 + 360 * f), clockwise: false)
                ctx.stroke(prog, with: .color(hpc), style: StrokeStyle(lineWidth: t, lineCap: .round))
                let tx = Text("\(pct)").font(.system(size: max(9.0, d * 0.34), weight: .heavy)).foregroundColor(.white)
                ctx.draw(tx, at: center, anchor: .center)
            } else {
                let segs = 8
                let gap: CGFloat = 1.5
                let wbar = sz.width - 12
                let x0: CGFloat = 6
                let segW = (wbar - CGFloat(segs - 1) * gap) / CGFloat(segs)
                let y0 = (sz.height - (t + 2)) / 2
                let bgR = CGRect(x: x0 - 1.5, y: y0 - 1.5, width: wbar + 3, height: t + 2 + 3)
                ctx.fill(Path(roundedRect: bgR, cornerRadius: 3), with: .color(Color.black.opacity(0.5)))
                ctx.stroke(Path(roundedRect: bgR, cornerRadius: 3), with: .color(Color.white.opacity(0.35)), lineWidth: 0.5)
                for i in 0..<segs {
                    let on = (Double(i) + 0.5) / Double(segs) <= f
                    let rr = CGRect(x: x0 + CGFloat(i) * (segW + gap), y: y0, width: segW, height: t + 2)
                    ctx.fill(Path(roundedRect: rr, cornerRadius: 1.5), with: .color(on ? hpc : Color.white.opacity(0.15)))
                }
            }
        }
        .frame(width: 86, height: 52)
    }
}

struct QZSampleText: View {
    let text: String
    let style: Int
    let colorIdx: Int
    let size: Double
    let alpha: Double
    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .bold))
            .foregroundColor(vkColor(colorIdx).opacity(max(0.2, alpha)))
            .padding(.horizontal, style == 2 ? 5 : 0)
            .padding(.vertical, style == 1 ? 2 : 0)
            .background(
                Group {
                    if style == 1 { RoundedRectangle(cornerRadius: 4).fill(Color.black.opacity(0.55)) }
                    else if style == 2 { RoundedRectangle(cornerRadius: 4).fill(vkColor(colorIdx).opacity(0.22)) }
                    else { Color.clear }
                }
            )
            .overlay(
                Group {
                    if style == 2 { RoundedRectangle(cornerRadius: 4).stroke(vkColor(colorIdx).opacity(0.8), lineWidth: 0.6) }
                    else { Color.clear }
                }
            )
            .frame(height: 30)
    }
}

struct QZSampleTeam: View {
    let style: Int
    @AppStorage("qcTeamColor") private var colorIdx = 0
    @AppStorage("qcTeamSize") private var size = 14.0
    @AppStorage("qcTeamAlpha") private var alpha = 1.0
    var body: some View {
        let c = vkColor(colorIdx).opacity(max(0.2, min(1.0, alpha)))
        ZStack {
            if style == 0 {
                RoundedRectangle(cornerRadius: 4).fill(c).frame(width: 22, height: 16)
                Text("T").font(.system(size: 10, weight: .heavy)).foregroundColor(.black)
            } else if style == 1 {
                Circle().fill(c).frame(width: 16, height: 16)
            } else {
                RoundedRectangle(cornerRadius: 2).fill(c).frame(width: 22, height: 5)
            }
        }
        .frame(height: 30)
    }
}

struct QZSampleWarn: View {
    let style: Int
    @AppStorage("qcWarnColor") private var colorIdx = 0
    @AppStorage("qcWarnSize") private var size = 12.0
    @AppStorage("qcWarnAlpha") private var alpha = 1.0
    var body: some View {
        let c = vkColor(colorIdx).opacity(max(0.2, min(1.0, alpha)))
        ZStack {
            Circle().stroke(Color.white.opacity(0.25), lineWidth: 1).frame(width: 26, height: 26)
            if style == 0 {
                Circle().fill(c).frame(width: 8, height: 8)
            } else if style == 1 {
                Image(systemName: "arrowtriangle.up.fill").font(.system(size: 10)).foregroundColor(c)
            } else {
                RoundedRectangle(cornerRadius: 1).fill(c).frame(width: 4, height: 12)
            }
        }
        .frame(height: 30)
    }
}

struct QZSampleRay: View {
    let style: Int
    @AppStorage("qcRayColor") private var colorIdx = 0
    @AppStorage("qcRaySize") private var size = 1.5
    @AppStorage("qcRayAlpha") private var alpha = 1.0
    var body: some View {
        Canvas { ctx, sz in
            var p = Path()
            if style == 0 {
                p.move(to: CGPoint(x: sz.width / 2, y: sz.height - 2))
                p.addLine(to: CGPoint(x: sz.width / 2, y: 3))
            } else if style == 1 {
                p.move(to: CGPoint(x: sz.width / 2, y: 2))
                p.addLine(to: CGPoint(x: sz.width / 2, y: sz.height - 3))
            } else {
                p.move(to: CGPoint(x: 3, y: sz.height / 2))
                p.addLine(to: CGPoint(x: sz.width - 3, y: sz.height / 2))
            }
            ctx.stroke(p, with: .color(vkColor(colorIdx).opacity(max(0.2, min(1.0, alpha)))),
                       lineWidth: CGFloat(max(1.0, min(4.0, size))))
        }
        .frame(width: 60, height: 30)
    }
}

struct QZDrawSettings: View {
    @AppStorage("qcBoxStyle") private var boxStyle = 0
    @AppStorage("qcTheme") private var theme = 0
    @AppStorage("qcOutline") private var boxOutline = true
    @AppStorage("qcLineW") private var lineW = 1.6
    @AppStorage("qcOpacity") private var opacity = 1.0
    @AppStorage("qcTextSize") private var textSize = 9.0
    @AppStorage("qcFps") private var fps = 30.0
    @AppStorage("qcHpStyle") private var hpStyle = 0
    @AppStorage("qcHpColor") private var hpColorIdx = 0
    @AppStorage("qcHpThick") private var hpThick = 3.0
    @AppStorage("qcHpAlpha") private var hpAlpha = 1.0
    @AppStorage("qcNameStyle") private var nameStyle = 0
    @AppStorage("qcNameColor") private var nameColor = 0
    @AppStorage("qcNameSize") private var nameSize = 11.0
    @AppStorage("qcNameAlpha") private var nameAlpha = 1.0
    @AppStorage("qcDistStyle") private var distStyle = 0
    @AppStorage("qcDistColor") private var distColor = 0
    @AppStorage("qcDistSize") private var distSize = 11.0
    @AppStorage("qcDistAlpha") private var distAlpha = 1.0
    @AppStorage("qcTeamStyle") private var teamStyle = 0
    @AppStorage("qcTeamColor") private var teamColor = 0
    @AppStorage("qcTeamSize") private var teamSize = 14.0
    @AppStorage("qcTeamAlpha") private var teamAlpha = 1.0
    @AppStorage("qcWarnStyle") private var warnStyle = 0
    @AppStorage("qcWarnColor") private var warnColor = 0
    @AppStorage("qcWarnSize") private var warnSize = 12.0
    @AppStorage("qcWarnAlpha") private var warnAlpha = 1.0
    @AppStorage("qcRayStyle") private var rayStyle = 0
    @AppStorage("qcRayColor") private var rayColor = 0
    @AppStorage("qcRaySize") private var raySize = 1.5
    @AppStorage("qcRayAlpha") private var rayAlpha = 1.0

    private var fpsSel: Binding<Int> {
        Binding(get: { Int(fps) }, set: { fps = Double($0) })
    }

    var body: some View {
        VStack(spacing: 12) {
            VKCard(title: "框样式") {
                VStack(spacing: 8) {
                    VKChips(items: [("方框", 0), ("四角", 1), ("圆角", 2)], sel: $boxStyle)
                    QZSampleRow(labels: ["方框", "四角", "圆角"], sel: boxStyle) { i in QZSampleBox(styleIdx: i) }
                }
            }
            VKCard(title: "框颜色") {
                VKChips(items: [("荧光绿", 0), ("冰蓝", 1), ("电紫", 2), ("琥珀", 3)], sel: $theme)
            }
            VKCard(title: "框细调") {
                VStack(spacing: 12) {
                    HStack {
                        Text("描边（黑边衬底）").font(.system(size: 14)).foregroundColor(.white.opacity(0.9))
                        Spacer()
                        Toggle("", isOn: $boxOutline).labelsHidden().tint(VK.accent)
                    }
                    QZSlider(label: "线宽", value: $lineW, range: 1...3)
                    QZSlider(label: "透明度", value: $opacity, range: 0.3...1, mul: 100)
                    QZSlider(label: "文字大小", value: $textSize, range: 7...14)
                }
            }
            VKCard(title: "血量样式") {
                VStack(spacing: 8) {
                    VKChips(items: [("百分比", 0), ("圆环", 1), ("分段", 2)], sel: $hpStyle)
                    QZSampleRow(labels: ["百分比", "圆环", "分段"], sel: hpStyle) { i in QZSampleHp(styleIdx: i) }
                    QZColorChips(sel: $hpColorIdx)
                    QZSlider(label: "粗细", value: $hpThick, range: 2...8)
                    QZSlider(label: "透明度", value: $hpAlpha, range: 0.2...1, mul: 100)
                }
            }
            VKCard(title: "名字") {
                VStack(spacing: 8) {
                    VKChips(items: [("白字", 0), ("底框", 1), ("标签", 2)], sel: $nameStyle)
                    QZSampleRow(labels: ["白字", "底框", "标签"], sel: nameStyle) { i in
                        QZSampleText(text: "玩家123", style: i, colorIdx: nameColor, size: nameSize, alpha: nameAlpha)
                    }
                    QZColorChips(sel: $nameColor)
                    QZSlider(label: "大小", value: $nameSize, range: 8...20)
                    QZSlider(label: "透明度", value: $nameAlpha, range: 0.2...1, mul: 100)
                }
            }
            VKCard(title: "距离") {
                VStack(spacing: 8) {
                    VKChips(items: [("纯数字", 0), ("带底", 1), ("标签", 2)], sel: $distStyle)
                    QZSampleRow(labels: ["纯数字", "带底", "标签"], sel: distStyle) { i in
                        QZSampleText(text: "23m", style: i, colorIdx: distColor, size: distSize, alpha: distAlpha)
                    }
                    QZColorChips(sel: $distColor)
                    QZSlider(label: "大小", value: $distSize, range: 8...20)
                    QZSlider(label: "透明度", value: $distAlpha, range: 0.2...1, mul: 100)
                }
            }
            VKCard(title: "队标") {
                VStack(spacing: 8) {
                    VKChips(items: [("方块", 0), ("圆点", 1), ("短条", 2)], sel: $teamStyle)
                    QZSampleRow(labels: ["方块", "圆点", "短条"], sel: teamStyle) { i in QZSampleTeam(style: i) }
                    QZColorChips(sel: $teamColor)
                    QZSlider(label: "大小", value: $teamSize, range: 8...24)
                    QZSlider(label: "透明度", value: $teamAlpha, range: 0.2...1, mul: 100)
                }
            }
            VKCard(title: "预警（360° 环绕）") {
                VStack(spacing: 8) {
                    VKChips(items: [("圆点", 0), ("三角", 1), ("竖条", 2)], sel: $warnStyle)
                    QZSampleRow(labels: ["圆点", "三角", "竖条"], sel: warnStyle) { i in QZSampleWarn(style: i) }
                    QZColorChips(sel: $warnColor)
                    QZSlider(label: "大小", value: $warnSize, range: 6...24)
                    QZSlider(label: "透明度", value: $warnAlpha, range: 0.2...1, mul: 100)
                }
            }
            VKCard(title: "射线") {
                VStack(spacing: 8) {
                    VKChips(items: [("从下", 0), ("从上", 1), ("横线", 2)], sel: $rayStyle)
                    QZSampleRow(labels: ["从下", "从上", "横线"], sel: rayStyle) { i in QZSampleRay(style: i) }
                    QZColorChips(sel: $rayColor)
                    QZSlider(label: "粗细", value: $raySize, range: 1...4)
                    QZSlider(label: "透明度", value: $rayAlpha, range: 0.2...1, mul: 100)
                }
            }
            VKCard(title: "扫描帧率") {
                VKChips(items: [("30 帧", 30), ("60 帧", 60), ("120 帧", 120)], sel: fpsSel)
            }
        }
    }
}

struct QZPreview: View {
    @ObservedObject var eng: QZCheatEngine
    @AppStorage("qcShowBox") private var showBox = true
    @AppStorage("qcShowName") private var showName = true
    @AppStorage("qcShowHP") private var showHP = true
    @AppStorage("qcShowDist") private var showDist = true
    @AppStorage("qcShowTeam") private var showTeam = true
    @AppStorage("qcWarn") private var showWarn = false
    @AppStorage("qcRay") private var showRay = false
    @AppStorage("qcBoxStyle") private var boxStyle = 0
    @AppStorage("qcTheme") private var theme = 0
    @AppStorage("qcOutline") private var boxOutline = true
    @AppStorage("qcLineW") private var lineW = 1.6
    @AppStorage("qcOpacity") private var opacity = 1.0
    @AppStorage("qcHpStyle") private var hpStyle = 0
    @AppStorage("qcHpColor") private var hpColorIdx = 0
    @AppStorage("qcHpThick") private var hpThick = 3.0
    @AppStorage("qcHpAlpha") private var hpAlpha = 1.0
    @AppStorage("qcNameStyle") private var nameStyle = 0
    @AppStorage("qcNameColor") private var nameColor = 0
    @AppStorage("qcNameSize") private var nameSize = 11.0
    @AppStorage("qcNameAlpha") private var nameAlpha = 1.0
    @AppStorage("qcDistStyle") private var distStyle = 0
    @AppStorage("qcDistColor") private var distColor = 0
    @AppStorage("qcDistSize") private var distSize = 11.0
    @AppStorage("qcDistAlpha") private var distAlpha = 1.0
    @AppStorage("qcTeamStyle") private var teamStyle = 0
    @AppStorage("qcTeamColor") private var teamColor = 0
    @AppStorage("qcTeamSize") private var teamSize = 14.0
    @AppStorage("qcTeamAlpha") private var teamAlpha = 1.0
    @AppStorage("qcWarnStyle") private var warnStyle = 0
    @AppStorage("qcWarnColor") private var warnColor = 0
    @AppStorage("qcWarnSize") private var warnSize = 12.0
    @AppStorage("qcWarnAlpha") private var warnAlpha = 1.0
    @AppStorage("qcRayStyle") private var rayStyle = 0
    @AppStorage("qcRayColor") private var rayColor = 0
    @AppStorage("qcRaySize") private var raySize = 1.5
    @AppStorage("qcRayAlpha") private var rayAlpha = 1.0

    private var shown: [QZBox] {
        eng.hits.filter { b in
            if b.isSelf { return false }
            if !b.enemy { return false }
            return true
        }
    }

    private func boxColor(_ b: QZBox) -> Color {
        if !b.enemy { return Color(red: 1.0, green: 0.75, blue: 0.2) }
        switch theme {
        case 0: return Color(red: 0.45, green: 1.0, blue: 0.45)
        case 1: return Color(red: 0.40, green: 0.80, blue: 1.0)
        case 2: return Color(red: 0.70, green: 0.50, blue: 1.0)
        default: return Color(red: 1.0, green: 0.75, blue: 0.25)
        }
    }

    var body: some View {
        VStack(spacing: 10) {
            if shown.isEmpty {
                Text("现在没框：进对局后才有（屏内 \(eng.hitCount) 人）")
                    .font(.system(size: 12)).foregroundColor(VK.dim)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            GeometryReader { geo in
                let s = geo.size.width / CGFloat(max(1.0, eng.screenW))
                let W = geo.size.width
                let H = geo.size.width * CGFloat(eng.screenH / max(1.0, eng.screenW))
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.black.opacity(0.55))
                    Canvas { ctx, _ in
                        let lw = CGFloat(max(1.0, min(3.0, lineW)))
                        let alpha = max(0.25, min(1.0, opacity))
                        let t = CGFloat(max(2.0, min(8.0, hpThick)))
                        // 360° 方位标：只对「视野外/背后」的敌人（视野里看到的不标）
                        if showWarn {
                            for d in eng.dirs {
                                let a = d.ang * Double.pi / 180.0
                                let vx = CGFloat(sin(a))
                                let vy = CGFloat(-cos(a))
                                let tx = (W / 2) / max(abs(vx), 0.0001)
                                let ty = (H / 2) / max(abs(vy), 0.0001)
                                let te = min(tx, ty)
                                let px = W / 2 + vx * te
                                let py = H / 2 + vy * te
                                let wc = vkColor(warnColor).opacity(max(0.2, min(1.0, warnAlpha)))
                                let sz = CGFloat(max(14.0, min(28.0, warnSize + 8)))
                                if warnStyle == 0 {
                                    ctx.fill(Path(ellipseIn: CGRect(x: px - sz / 2, y: py - sz / 2, width: sz, height: sz)), with: .color(wc))
                                } else if warnStyle == 1 {
                                    var p = Path()
                                    p.move(to: CGPoint(x: px, y: py - sz / 2))
                                    p.addLine(to: CGPoint(x: px + sz / 2, y: py + sz / 2))
                                    p.addLine(to: CGPoint(x: px - sz / 2, y: py + sz / 2))
                                    p.closeSubpath()
                                    ctx.fill(p, with: .color(wc))
                                } else {
                                    ctx.fill(Path(roundedRect: CGRect(x: px - sz / 3, y: py - sz / 2, width: sz * 2 / 3, height: sz), cornerRadius: 2), with: .color(wc))
                                }
                                let dtx = Text("\(Int(d.dist))m").font(.system(size: 9, weight: .heavy)).foregroundColor(.white)
                                ctx.draw(dtx, at: CGPoint(x: px, y: py), anchor: .center)
                            }
                        }
                        for b in shown {
                            let x = CGFloat(b.rect.minX) * s
                            let y = CGFloat(b.rect.minY) * s
                            let bw = max(2.0, CGFloat(b.rect.width) * s)
                            let bh = max(2.0, CGFloat(b.rect.height) * s)
                            let r = CGRect(x: x, y: y, width: bw, height: bh)
                            let c = boxColor(b).opacity(alpha)

                            // ---- 射线 ----
                            if showRay {
                                var p = Path()
                                if rayStyle == 0 {
                                    p.move(to: CGPoint(x: W / 2, y: H)); p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
                                } else if rayStyle == 1 {
                                    p.move(to: CGPoint(x: W / 2, y: 0)); p.addLine(to: CGPoint(x: r.midX, y: r.minY))
                                } else {
                                    p.move(to: CGPoint(x: 0, y: r.midY)); p.addLine(to: CGPoint(x: r.midX, y: r.midY))
                                }
                                ctx.stroke(p, with: .color(vkColor(rayColor).opacity(max(0.2, min(1.0, rayAlpha)))),
                                           lineWidth: CGFloat(max(1.0, min(4.0, raySize))))
                            }

                            // ---- 方框 ----
                            if showBox {
                                let boxPath: Path
                                if boxStyle == 1 {
                                    var p = Path()
                                    let L = max(4.0, min(bw, bh) * 0.28)
                                    p.move(to: CGPoint(x: r.minX, y: r.minY + L)); p.addLine(to: CGPoint(x: r.minX, y: r.minY)); p.addLine(to: CGPoint(x: r.minX + L, y: r.minY))
                                    p.move(to: CGPoint(x: r.maxX - L, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.minY + L))
                                    p.move(to: CGPoint(x: r.maxX, y: r.maxY - L)); p.addLine(to: CGPoint(x: r.maxX, y: r.maxY)); p.addLine(to: CGPoint(x: r.maxX - L, y: r.maxY))
                                    p.move(to: CGPoint(x: r.minX + L, y: r.maxY)); p.addLine(to: CGPoint(x: r.minX, y: r.maxY)); p.addLine(to: CGPoint(x: r.minX, y: r.maxY - L))
                                    boxPath = p
                                } else {
                                    boxPath = RoundedRectangle(cornerRadius: boxStyle == 2 ? 6 : 0, style: .continuous).path(in: r)
                                }
                                if boxOutline { ctx.stroke(boxPath, with: .color(Color.black.opacity(0.55)), lineWidth: lw + 2) }
                                ctx.stroke(boxPath, with: .color(c), lineWidth: lw)
                            }

                            // ---- 血条 ----
                            let f = max(0.0, min(1.0, b.hpMax > 0 ? b.hp / b.hpMax : 0.0))
                            let pct = Int((f * 100).rounded())
                            let hpc = vkColor(hpColorIdx).opacity(max(0.2, min(1.0, hpAlpha)))
                            if showHP {
                                if hpStyle == 0 {
                                    let tx = Text("\(pct)%").font(.system(size: 11, weight: .heavy)).foregroundColor(.white)
                                    ctx.draw(tx, at: CGPoint(x: r.midX, y: r.minY - 9), anchor: .center)
                                } else if hpStyle == 1 {
                                    let d = max(20.0, t * 7.0)
                                    let center = CGPoint(x: r.minX - d / 2 - 4, y: r.midY)
                                    var bg = Path(); bg.addArc(center: center, radius: d / 2, startAngle: .degrees(-90), endAngle: .degrees(270), clockwise: false)
                                    ctx.stroke(bg, with: .color(Color.black.opacity(0.5)), lineWidth: t + 2)
                                    ctx.stroke(bg, with: .color(Color.white.opacity(0.25)), lineWidth: 1)
                                    var prog = Path()
                                    prog.addArc(center: center, radius: d / 2, startAngle: .degrees(-90), endAngle: .degrees(-90 + 360 * f), clockwise: false)
                                    if f > 0.001 {
                                        ctx.stroke(prog, with: .color(hpc), style: StrokeStyle(lineWidth: t, lineCap: .round))
                                    }
                                    let tx = Text("\(pct)").font(.system(size: max(9.0, d * 0.34), weight: .heavy)).foregroundColor(.white)
                                    ctx.draw(tx, at: center, anchor: .center)
                                } else {
                                    let segs = 8
                                    let gap: CGFloat = 1.5
                                    let wbar = max(bw, 36.0)
                                    let x0 = r.midX - wbar / 2
                                    let segW = (wbar - CGFloat(segs - 1) * gap) / CGFloat(segs)
                                    let y0 = r.minY - 8 - (t + 2)
                                    let bgR = CGRect(x: x0 - 1.5, y: y0 - 1.5, width: wbar + 3, height: t + 2 + 3)
                                    ctx.fill(Path(roundedRect: bgR, cornerRadius: 3), with: .color(Color.black.opacity(0.5)))
                                    ctx.stroke(Path(roundedRect: bgR, cornerRadius: 3), with: .color(Color.white.opacity(0.35)), lineWidth: 0.5)
                                    for i in 0..<segs {
                                        let on = (Double(i) + 0.5) / Double(segs) <= f
                                        let rr = CGRect(x: x0 + CGFloat(i) * (segW + gap), y: y0, width: segW, height: t + 2)
                                        ctx.fill(Path(roundedRect: rr, cornerRadius: 1.5), with: .color(on ? hpc : Color.white.opacity(0.15)))
                                    }
                                }
                            }

                            // ---- 名字 ----
                            if showName && !b.name.isEmpty {
                                let tx = Text(b.name)
                                    .font(.system(size: CGFloat(max(8.0, min(20.0, nameSize))), weight: .bold))
                                    .foregroundColor(vkColor(nameColor).opacity(max(0.2, min(1.0, nameAlpha))))
                                ctx.draw(tx, at: CGPoint(x: r.midX, y: r.minY - 22), anchor: .center)
                            }

                            // ---- 距离 ----
                            if showDist {
                                let tx = Text("\(Int(b.dist))m")
                                    .font(.system(size: CGFloat(max(8.0, min(20.0, distSize))), weight: .bold))
                                    .foregroundColor(vkColor(distColor).opacity(max(0.2, min(1.0, distAlpha))))
                                ctx.draw(tx, at: CGPoint(x: r.midX, y: r.maxY + 10), anchor: .center)
                            }

                            // ---- 队标 ----
                            if showTeam {
                                let c2 = vkColor(teamColor).opacity(max(0.2, min(1.0, teamAlpha)))
                                let bx = r.minX - 12
                                let by = r.minY - 12
                                if teamStyle == 0 {
                                    ctx.fill(Path(roundedRect: CGRect(x: bx, y: by, width: 22, height: 14), cornerRadius: 4), with: .color(c2))
                                } else if teamStyle == 1 {
                                    ctx.fill(Path(ellipseIn: CGRect(x: bx + 3, y: by, width: 14, height: 14)), with: .color(c2))
                                } else {
                                    ctx.fill(Path(roundedRect: CGRect(x: bx, y: by + 5, width: 22, height: 5), cornerRadius: 2), with: .color(c2))
                                }
                            }

                        }
                    }
                }
            }
            .aspectRatio(max(0.1, CGFloat(eng.screenW / eng.screenH)), contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }
}


struct QZDiagPage: View {
    @EnvironmentObject private var mgr: laramgr
    @ObservedObject var eng: QZCheatEngine
    @Binding var page: QZPage
    @State private var tip = ""
    @State private var sbxMsg = ""
    @AppStorage("keepAlive") private var keepAlive = true

    private var ver: String {
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "?"
    }

    var body: some View {
        VStack(spacing: 12) {
            VKCard(title: "内核状态") {
                VStack(spacing: 8) {
                    VKInfoRow("内核读写", mgr.dsready ? "已就绪 ✓" : "未注入 ✗")
                    VKInfoRow("载体", eng.carrier)
                    VKInfoRow("游戏进程", eng.gamePid > 0 ? "PID \(eng.gamePid)" : "—")
                    VKInfoRow("屏内命中", "\(eng.hitCount)")
                    VKInfoRow("当前状态", eng.status)
                    VKInfoRow("支持情况", QZSupportIndex.localSummary())
                }
            }
            VKCard(title: "错误 / 详情") {
                Text(eng.detail.isEmpty ? "没有错误" : eng.detail)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundColor(eng.detail.isEmpty ? VK.dim : Color(red: 1.0, green: 0.6, blue: 0.4))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            VKCard(title: "工具") {
                VStack(spacing: 10) {
                    diagButton("探针：SpringBoard 的 csflags") {
                        DispatchQueue.global().async {
                            let r = qz_sb_probe()
                            DispatchQueue.main.async { tip = "探针跑完（\(r)），看日志 [probe] 行" }
                        }
                    }
                    diagButton("复制日志") {
                        UIPasteboard.general.string = globallogger.allLogText()
                        tip = "日志已复制到剪贴板"
                    }
                    diagButton("清空日志") {
                        globallogger.clear()
                        tip = "日志已清空"
                    }
                }
            }
            if !tip.isEmpty {
                Text(tip).font(.system(size: 12)).foregroundColor(VK.accent)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            VKCard(title: "沙箱逃逸（hotd0g）") {
                VStack(spacing: 10) {
                    Text(sbxMsg.isEmpty ? "能读/写 /private/var/mobile/Containers、Media、Library 下的文件" : sbxMsg)
                        .font(.system(size: 12)).foregroundColor(VK.dim)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    diagButton("打通沙箱（hotd0g）") {
                        let dd = hd_connect()
                        let ok = (dd?["ok"] as? Bool) ?? false
                        if ok {
                            let lst = hd_list("/private/var/mobile/Containers/Data/Application")
                            let n = (lst?["entries"] as? [Any])?.count ?? 0
                            sbxMsg = "沙箱已打通 \(n) 个 App 目录可读"
                        } else {
                            sbxMsg = "沙箱没通：" + String(String(describing: dd).prefix(140))
                        }
                    }
                }
            }
            VKCard(title: "后台保活") {
                VKToggleRow(title: "常驻后台（静音音频保活）", isOn: $keepAlive)
                    .onChange(of: keepAlive) { on in
                        if on != kaenabled { toggleka() }
                    }
            }
            VKCard(title: "关于设备") {
                VStack(spacing: 8) {
                    VKInfoRow("版本", "v\(ver)")
                    VKInfoRow("系统", "iOS \(UIDevice.current.systemVersion)")
                }
            }
        }
    }

    private func diagButton(_ title: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.system(size: 14, weight: .semibold)).foregroundColor(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white.opacity(0.10)))
        }
        .buttonStyle(.plain)
    }
}

struct QZAboutSheet: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("关于").font(.system(size: 20, weight: .bold))
                Spacer()
                Button("关闭") { dismiss() }
            }
            Text("Van-内核")
                .font(.system(size: 16, weight: .semibold))
            Text("内核读写：ANE F2 → socket 载体（MTE 安全）\n适用：iOS 27.0 – 27.2.1 未越狱设备\n用法：点「打开游戏」→ 进对局自动出框")
                .font(.system(size: 13)).foregroundColor(.secondary)
            Spacer()
        }
        .padding(20)
    }
}


struct QZDir: Identifiable {
    let id: Int
    let ang: Double
    let dist: Double
}

struct QZBox: Identifiable {
    let id: UInt64
    let rect: CGRect
    let name: String
    let hp: Double
    let hpMax: Double
    let dist: Double
    let enemy: Bool
    let isSelf: Bool
    let team: Int32
}

// MARK: - 支持机型/系统索引（来自 lara-f2 /v1/index.json，2026-12-28 快照）
// 87 款机型（iPhone 35 + iPad 52）、1557 个 机型×系统 组合、29 个系统构建。
enum QZSupportIndex {
    static let json = """
{"machines":{"iPad12,1":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a","24C101","24C69"],"iPad12,2":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a","24C101","24C69"],"iPad13,1":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,10":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,11":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,16":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,17":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,18":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,19":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,2":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,4":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,5":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,6":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,7":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,8":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,9":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad14,1":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad14,10":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad14,11":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad14,2":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad14,3":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad14,4":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad14,5":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad14,6":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad14,8":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad14,9":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad15,3":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad15,4":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad15,5":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad15,6":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad15,7":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad15,8":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad16,1":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad16,10":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad16,11":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad16,2":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad16,3":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad16,4":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad16,5":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad16,6":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad16,8":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad16,9":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad17,1":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad17,2":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad17,3":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad17,4":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad19,1":["24B8120","24B8156"],"iPad19,2":["24B8120","24B8156"],"iPad8,10":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad8,11":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad8,12":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad8,9":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone12,1":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone12,3":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone12,5":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone12,8":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone13,1":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone13,2":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone13,3":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone13,4":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone14,2":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone14,3":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone14,4":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone14,5":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone14,6":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone14,7":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone14,8":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone15,2":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone15,3":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone15,4":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone15,5":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone16,1":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone16,2":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone17,1":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone17,2":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone17,3":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone17,4":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone17,5":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a","24C69"],"iPhone18,1":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone18,2":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone18,3":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone18,4":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone18,5":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone19,2":["24A427","24A435","24A437","24A446","24A8428","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone19,3":["24A427","24A435","24A437","24A446","24A8428","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone19,4":["24A94232","24A94425","24B91020","24B91034"],"iPhone19,7":["24A427","24A435","24A437","24A446","24A8428","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"]},"versions":{"24A435":"27.0","24A437":"27.0","24A446":"27.0.1","24A5355q":"27.0","24A5370h":"27.0","24A5380h":"27.0","24A5380l":"27.0","24A5390f":"27.0","24A5408d":"27.0","24A5418b":"27.0","24A5424a":"27.0","24A5430a":"27.0","24B115":"27.2","24B119":"27.2","24B156":"27.2.1","24B5084k":"27.2","24B5089g":"27.2","24B5099f":"27.2","24B5110a":"27.2","24C101":"27.3.1","24C69":"27.3","24B8120":"27.2","24B8156":"27.2.1","24A427":"27.0","24A8428":"27.0","24A94232":"27.1","24A94425":"27.1","24B91020":"27.2","24B91034":"27.2.1"}}
"""

    private static let parsed: (machines: [String: [String]], versions: [String: String]) = {
        guard let obj = try? JSONSerialization.jsonObject(with: Data(json.utf8)),
              let d = obj as? [String: Any] else { return ([:], [:]) }
        var machines: [String: [String]] = [:]
        if let m = d["machines"] as? [String: [String]] { machines = m }
        var versions: [String: String] = [:]
        if let v = d["versions"] as? [String: String] { versions = v }
        return (machines, versions)
    }()

    static var machineCount: Int { parsed.machines.count }
    static var comboCount: Int { parsed.machines.values.reduce(0) { $0 + $1.count } }

    static func localMachine() -> String { String(cString: lara_profile_current_machine()) }
    static func localBuild() -> String { String(cString: lara_profile_current_build()) }

    static func isLocalSupported() -> Bool {
        let m = localMachine(), b = localBuild()
        return (parsed.machines[m] ?? []).contains(b)
    }

    static func localSummary() -> String {
        let m = localMachine(), b = localBuild()
        let builds = parsed.machines[m] ?? []
        if builds.isEmpty { return "\(m) · 机型未收录" }
        if builds.contains(b) {
            let v = parsed.versions[b] ?? "?"
            return "\(m) · iOS \(v) (\(b)) ✓ 支持"
        }
        return "\(m) · \(b) 这个版本没收录"
    }
}

// MARK: - 引擎（待命 → 自动接游戏 → 定时扫描 → 解析 → 发盒子）

final class QZCheatEngine: ObservableObject {
    enum Phase { case idle, injecting, armed, running }

    @Published var phase: Phase = .idle
    @Published var status = "点「一键开启」"
    @Published var detail = "先注入内核；没开游戏也会先待命"
    @Published var hits: [QZBox] = []
    @Published var dirs: [QZDir] = []
    @Published var screenW: Double = 2622
    @Published var screenH: Double = 1206
    @Published var gamePid: Int32 = 0
    @Published var carrier = "—"
    @Published var hitCount = 0
    @Published var lastNote = ""
    @Published var inMatch = false
    @Published var jsStarted = false
    private var jsStarting = false
    private var lastJSTry: TimeInterval = 0
    private var lastFileKey = ""
    private var fileWarned = false

    struct OneInfo {
        var name = ""
        var hp: Double = 0
        var hpMax: Double = 0
        var team: Int32 = -1
        var dist: Double = 0
        var isSelf = false
        var state: Int32 = 0
    }

    private let queue = DispatchQueue(label: "qz.cheat", qos: .userInitiated)
    private var timer: DispatchSourceTimer?
    private var pid: Int32 = 0
    private var pmap: UInt64 = 0
    private var base: UInt64 = 0
    private var busy = false
    private var lastScan: TimeInterval = 0
    private var kernelReady = false
    private var failCount = 0
    private var screenScale = 3.0
    private var ovHandle: UInt64 = 0
    private var ovReady = false
    private var lastOverlayTry: TimeInterval = 0
    private var lastOvPush: TimeInterval = 0
    private var lastRects: [Float] = []
    private var boxBuf = [qz_box_t](repeating: qz_box_t(), count: 32)
    private var lastUI: TimeInterval = 0
    private var lastMatchLog: TimeInterval = 0
    // 同一次游戏进程只走一次 vm_map 找主程序段（vm_map 条目在加载/切换时会变，反复走容易踩到释放的条目）
    private var baseCachePid: Int32 = 0
    private var baseCache: UInt64 = 0
    private var baseCacheSize: UInt64 = 0

    // MARK: 控制（主线程调用）

    func start() {
        guard phase == .idle else { return }
        let ud = UserDefaults.standard
        let autoWait = ud.object(forKey: "qcAutoWait") == nil ? true : ud.bool(forKey: "qcAutoWait")
        if !autoWait && !QZCheatEngine.gameRunning() {
            status = "没看到和平精英"
            detail = "设置里「没开游戏先待命」关着；先把游戏开起来再点"
            return
        }
        if !QZSupportIndex.isLocalSupported() {
            detail = "本机组合不在支持表里：\(QZSupportIndex.localSummary())"
        }
        status = "启动中…"
        if laramgr.shared.dsready {
            kernelReady = true
            arm()
        } else {
            phase = .injecting
            status = "注入内核中…"
            detail = "ANE 通道进内核，完了自动待命"
            laramgr.shared.run()
        }
    }

    func onKernelReady() {
        kernelReady = true
        if phase == .injecting { arm() }
    }

    func stop() {
        timer?.cancel()
        timer = nil
        stopJSOverlay()
        if ovReady, let proc = laramgr.shared.sbProc {
            qz_ov_destroy(proc, ovHandle)
        }
        ovReady = false
        ovHandle = 0
        phase = .idle
        status = "已停止"
        detail = "再点「一键开启」重新待命"
        hits = []
        hitCount = 0
        qzAutoMode = false
    }

    // MARK: - QuickLoader 悬浮绘制（SpringBoard persistent session + JavaScriptCore）

    /// 在 SpringBoard 里开透明悬浮窗画框（QuickLoader JS）。会话没开会先 rcinit。
    func startJSOverlay() {
        guard !jsStarted, !jsStarting else { return }
        let nowT = CACurrentMediaTime()
        if nowT - lastJSTry < 1.0 { return }
        lastJSTry = nowT
        let m = laramgr.shared
        guard m.dsready else {
            detail = "内核未就绪，先点「开启绘制」"
            return
        }
        if m.rcready, let proc = m.sbProc {
            jsStarting = true
            let sb = UIScreen.main.bounds
            let sw = Double(min(sb.width, sb.height))
            let sh = Double(max(sb.width, sb.height))
            let sc = Double(UIScreen.main.scale)
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                qz_rc_set_session(proc, Int32(proc.pid))
                let ok = qz_overlay_start_with_size(sw, sh, sc)
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.jsStarting = false
                    self.jsStarted = ok
                    if ok {
                        self.detail = "悬浮窗绘制已开启（SpringBoard + QuickLoader）"
                        print("[qzjs] overlay started sw=\(sw) sh=\(sh) sc=\(sc)")
                    } else {
                        self.detail = "QuickLoader 启动失败（看日志 [QZJS] / [JS] 行）"
                        print("[qzjs] overlay start failed")
                    }
                }
            }
        } else if !m.rcrunning {
            jsStarting = true
            detail = "正在连 SpringBoard 会话（RemoteCall）…"
            m.rcinit(process: "SpringBoard") { [weak self] ok in
                guard let self else { return }
                self.jsStarting = false
                self.lastJSTry = 0
                if ok {
                    DispatchQueue.main.async { self.startJSOverlay() }
                } else {
                    self.detail = "SpringBoard 会话失败（看日志 remote call init）"
                }
            }
        }
    }

    func stopJSOverlay() {
        guard jsStarted || jsStarting else { return }
        jsStarted = false
        jsStarting = false
        DispatchQueue.global(qos: .userInitiated).async {
            qz_overlay_stop()
        }
    }

    /// 把要画的框写进共享文件 /var/mobile/Library/Caches/van_box.dat（点坐标，横屏）
    private func writeVanBoxFile(_ list: [QZBox]) {
        let sc = Double(screenScale > 0 ? screenScale : 3.0)
        var parts: [String] = [String(list.count)]
        for b in list {
            let r = b.rect
            parts.append(String(format: "%.1f", Double(r.origin.x) / sc))
            parts.append(String(format: "%.1f", Double(r.origin.y) / sc))
            parts.append(String(format: "%.1f", Double(r.size.width) / sc))
            parts.append(String(format: "%.1f", Double(r.size.height) / sc))
        }
        let text = parts.joined(separator: " ")
        if text == lastFileKey { return }
        lastFileKey = text
        let url = URL(fileURLWithPath: "/var/mobile/Library/Caches/van_box.dat")
        do {
            try text.write(to: url, atomically: true, encoding: .utf8)
        } catch {
            if !fileWarned {
                fileWarned = true
                print("[qzjs] van_box.dat 写入失败: \(error.localizedDescription)")
            }
        }
    }

    /// 从 Documents 里导入 profile（签名 JSON 信封）：验签通过就写缓存并当场生效
    func importLocalProfile() -> String {
        let fm = FileManager.default
        let docs = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let files = (try? fm.contentsOfDirectory(at: docs, includingPropertiesForKeys: nil)) ?? []
        let m = QZSupportIndex.localMachine()
        let b = QZSupportIndex.localBuild()
        var tried = 0
        var lastErr = ""
        for f in files.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
            let ext = f.pathExtension.lowercased()
            guard ext == "json" || ext == "txt" else { continue }
            guard let data = try? Data(contentsOf: f), data.count > 100 else { continue }
            tried += 1
            var errBuf = [CChar](repeating: 0, count: 256)
            let ok: Bool = data.withUnsafeBytes { raw -> Bool in
                guard let base = raw.bindMemory(to: UInt8.self).baseAddress else { return false }
                return m.withCString { mc in
                    b.withCString { bc in
                        lara_profile_verify_signed_bytes(base, data.count, mc, bc, true, &errBuf, 256)
                    }
                }
            }
            if ok {
                let cachePath = String(cString: lara_profile_cached_path(m, b))
                try? data.write(to: URL(fileURLWithPath: cachePath))
                return "导入成功：\(f.lastPathComponent)（已生效）"
            }
            lastErr = String(cString: errBuf)
        }
        if tried == 0 { return "Documents 里没找到 json 文件" }
        return "试了 \(tried) 个文件，都通不过：\(lastErr)"
    }

    /// 还原内核 socket 队列（防 App 被杀时 sbflush panic）；断开后要重开 App 才能再扫
    func safeDisconnect() {
        timer?.cancel()
        timer = nil
        stopJSOverlay()
        if ovReady, let proc = laramgr.shared.sbProc {
            qz_ov_destroy(proc, ovHandle)
        }
        ovReady = false
        ovHandle = 0
        phase = .idle
        status = "已断开"
        detail = "正在还原 socket 队列…"
        hits = []
        hitCount = 0
        qzAutoMode = false
        queue.async { [weak self] in
            ds_suspend_carrier()
            DispatchQueue.main.async {
                self?.detail = "socket 队列已还原，现在退出 App 安全"
            }
        }
    }

    // MARK: 待命

    private func arm() {
        phase = .armed
        status = "已注入 · 待命中"
        detail = "现在去开和平精英，进游戏自动出框"
        let ud = UserDefaults.standard
        let keep = ud.object(forKey: "qcKeepAlive") == nil ? true : ud.bool(forKey: "qcKeepAlive")
        // 待命/运行期间一直跳过后台挂起（穿透切到游戏、RemoteCall 要一直活着）
        qzAutoMode = true
        if keep && !kaenabled { toggleka() }
        carrier = laramgr.shared.mteSafeMode ? "socket 载体" : (laramgr.shared.mteDegradedMode ? "ANE 直读" : "—")
        lastNote = ""
        startTimer()
        // 待命时先把 SpringBoard 会话（RemoteCall）连好，进对局直接开 QuickLoader 悬浮窗
        DispatchQueue.main.async {
            let m = laramgr.shared
            if m.dsready, !m.rcready, !m.rcrunning {
                m.rcinit(process: "SpringBoard") { ok in
                    print("[qzjs] warm SpringBoard rcinit ok=\(ok)")
                }
            }
        }
        if carrier == "ANE 直读" { tryCarrierRetry(times: 3) }
        queue.async { [weak self] in
            let ud2 = UserDefaults.standard
            let hide = ud2.object(forKey: "qcHideProc") == nil ? true : ud2.bool(forKey: "qcHideProc")
            guard hide else { return }
            let n = Int(qz_hide_rename("mDNSResponder"))
            DispatchQueue.main.async {
                if n > 0 { self?.detail = "进程名已隐身（改 \(n) 处）" }
            }
        }
    }

    /// 内核起来后 socket 载体没成功的话，隔一会儿自动再试几次；成功了以后读写改走 socket，不再建 ANE 模型。
    func tryCarrierRetry(times: Int) {
        if carrier == "socket 载体" { return }
        queue.async { [weak self] in
            for _ in 0..<max(1, times) {
                usleep(1_500_000)
                let rc = Int(ds_resume_carrier())
                if rc == 0 {
                    DispatchQueue.main.async {
                        self?.carrier = "socket 载体"
                        self?.detail = "socket 通道已起（Terminus 同款）：后面读写不再建模型"
                    }
                    return
                }
            }
        }
    }

    /// 设置页手动重试：返回 (是否成功, 载体名)
    func retryCarrierNow(_ done: @escaping (Bool) -> Void) {
        queue.async { [weak self] in
            let rc = Int(ds_resume_carrier())
            DispatchQueue.main.async {
                if rc == 0 {
                    self?.carrier = "socket 载体"
                    self?.detail = "socket 通道已起（Terminus 同款）：后面读写不再建模型"
                }
                done(rc == 0)
            }
        }
    }

    /// 系统 Tab：重扫游戏侧偏移（QZ-UpdateHunter）
    func rescanOffsets() -> Int32 {
        return qz_off_scan(UInt32(pid), pmap, base)
    }

    private func startTimer() {
        timer?.cancel()
        let t = DispatchSource.makeTimerSource(queue: queue)
        t.schedule(deadline: .now() + 0.2, repeating: 0.008)
        t.setEventHandler { [weak self] in self?.tick() }
        t.resume()
        timer = t
    }

    // MARK: 帧循环（1-120 帧）

    private func tick() {
        if !kernelReady || phase == .idle || phase == .injecting { return }
        if busy { return }
        let now = CACurrentMediaTime()
        if phase == .armed {
            if now - lastScan < 1.0 { return }
            lastScan = now
            busy = true
            defer { busy = false }
            pickAndAttach()
            return
        }
        guard phase == .running else { return }
        let ud = UserDefaults.standard
        let rawFps = ud.object(forKey: "qcFps") == nil ? 30.0 : ud.double(forKey: "qcFps")
        let fps = max(1.0, min(120.0, rawFps))
        if now - lastScan < 1.0 / fps { return }
        lastScan = now
        busy = true
        defer { busy = false }
        guard pid != 0, pmap != 0, base != 0 else { return }

        let n = Int(qz_live_boxes(UInt32(pid), pmap, base, &boxBuf, 32))
        if n < 0 {
            failCount += 1
            if failCount >= 600 {
                failCount = 0
                resetGame()
                DispatchQueue.main.async {
                    self.phase = .armed
                    self.status = "游戏断开了 · 继续待命"
                    self.detail = "再开和平精英，自动接上"
                    self.hits = []
                    self.hitCount = 0
                }
            }
            return
        }
        failCount = 0

        var boxes: [QZBox] = []
        boxes.reserveCapacity(n)
        for i in 0..<n {
            var b = boxBuf[i]
            let nm: String = withUnsafePointer(to: &b.name) { ptr in
                ptr.withMemoryRebound(to: CChar.self, capacity: 24) { String(cString: $0) }
            }
            let dist = Double(b.dist)
            let h = max(60.0, min(240.0, 6000.0 / max(dist, 8.0)))
            let w = max(30.0, h * 0.45)
            let rect = CGRect(x: Double(b.sx) - w / 2, y: Double(b.sy) - h, width: w, height: h)
            boxes.append(QZBox(id: b.addr, rect: rect, name: nm,
                               hp: Double(b.hp), hpMax: Double(b.hpmax), dist: dist,
                               enemy: b.enemy != 0, isSelf: b.is_self != 0, team: b.team))
        }
        boxes.sort { $0.dist < $1.dist }
        let enemies = boxes.filter { !$0.isSelf && $0.enemy }
        let ovN = min(enemies.count, 32)
        qz_set_ov_count(Int32(ovN))
        for i in 0..<ovN {
            let r = enemies[i].rect
            qz_set_ov_rect(Int32(i), Float(r.origin.x), Float(r.origin.y), Float(r.size.width), Float(r.size.height))
        }
        writeVanBoxFile(Array(enemies.prefix(32)))
        var dirBuf = [qz_dir_t](repeating: qz_dir_t(), count: 32)
        let dn = max(0, Int(qz_last_dirs(&dirBuf, 32)))
        var dirs: [QZDir] = []
        for i in 0..<min(dn, 32) {
            dirs.append(QZDir(id: i, ang: Double(dirBuf[i].ang), dist: Double(dirBuf[i].dist)))
        }
        // 对局识别：屏内有除自己以外的人 → 在对局里；只有自己/没人 → 大厅/结算
        let inMatch = boxes.contains { !$0.isSelf }
        if inMatch && now - lastMatchLog > 1.0 {
            lastMatchLog = now
            print("[tick] inMatch n=\(n) cnt=\(boxes.count)")
        }
        if now - lastUI >= 0.066 {
        lastUI = now
        DispatchQueue.main.async {
            if inMatch {
                self.hits = boxes
                self.dirs = dirs
                self.hitCount = boxes.count
                self.lastNote = "屏内 \(boxes.count) 人"
                if self.phase == .running {
                    self.status = "对局中 · 绘制中"
                    self.detail = "PID \(self.pid) · 屏内 \(boxes.count)"
                    self.startJSOverlay()
                }
            } else {
                self.hits = []
                self.dirs = []
                self.hitCount = 0
                self.lastNote = "不在对局（大厅 / 结算）· 进对局自动画"
                if self.phase == .running {
                    self.status = "等待对局…"
                    self.detail = "进对局自动开画，退出自动停"
                }
            }
            self.inMatch = inMatch
        }
        }
        pushOverlay(inMatch ? boxes : [])
    }

    // 待命时每秒找一次游戏进程 → 挂接 → 读基址
    private func pickAndAttach() {
        var gpid: Int32 = 0
        let list = qzListProcesses()
        if let hit = list.first(where: { $0.name.lowercased().hasPrefix("shadowtracker") }) {
            gpid = hit.pid
        } else if list.isEmpty {
            var buf = [CChar](repeating: 0, count: 64)
            var p: Int32 = 0
            qz_krw_verbose(0)
            let found = qz_find_game_proc(&p, &buf, Int32(buf.count))
            qz_krw_verbose(1)
            if found == 1 && p > 0 { gpid = p }
        }
        if gpid == 0 {
            if pid != 0 { resetGame() }
            DispatchQueue.main.async {
                self.hits = []
                self.hitCount = 0
            }
            return
        }
        var pm: UInt64 = 0
        qz_krw_verbose(0)
        let rc1 = Int(krw_pid_pmap(UInt32(gpid), &pm))
        qz_krw_verbose(1)
        guard rc1 == 0, pm != 0 else {
            DispatchQueue.main.async { self.detail = "挂接失败 rc=\(rc1)，下一秒重试" }
            return
        }
        var b: UInt64 = 0
        var sz: UInt64 = 0
        var rc2 = 0
        if baseCachePid == gpid, baseCache != 0 {
            var hdr: UInt64 = 0
            if krw_pid_read_in_pmap(pm, baseCache, &hdr, 8) == 0, (hdr & 0xffffffff) == 0xfeedfacf {
                b = baseCache; sz = baseCacheSize; rc2 = 1
            }
        }
        if rc2 != 1 {
            qz_krw_verbose(0)
            rc2 = Int(qz_find_main_image(UInt32(gpid), pm, &b, &sz))
            qz_krw_verbose(1)
        }
        guard rc2 == 1, b != 0 else {
            DispatchQueue.main.async { self.detail = "读基址失败 rc=\(rc2)，下一秒重试" }
            return
        }
        baseCachePid = gpid; baseCache = b; baseCacheSize = sz
        pid = gpid
        pmap = pm
        base = b

        var scw = 0.0, sch = 0.0, ss = 3.0
        DispatchQueue.main.sync {
            let sbd = UIScreen.main.bounds
            let sc = UIScreen.main.scale
            scw = Double(max(sbd.width, sbd.height) * sc)
            sch = Double(min(sbd.width, sbd.height) * sc)
            ss = Double(sc)
        }
        screenScale = ss
        qz_set_screen(scw, sch)

        let ud = UserDefaults.standard
        let notify = ud.object(forKey: "qcNotify") == nil ? true : ud.bool(forKey: "qcNotify")
        DispatchQueue.main.async {
            self.screenW = scw
            self.screenH = sch
            self.gamePid = gpid
            self.phase = .running
            self.status = "运行中 · 已接上"
            self.detail = "PID \(gpid)"
            self.lastScan = 0
        }
    }

    // MARK: 悬浮窗推送

    private func pushOverlay(_ boxes: [QZBox]) {
        // 悬浮窗暂时停用：只留 App 内预览（先看扫描/预览会不会崩）
        return
        let ud = UserDefaults.standard
        let on = ud.object(forKey: "qcOverlay") == nil ? true : ud.bool(forKey: "qcOverlay")
        if !on { return }
        // 悬浮窗刷新率可调（qcOvHz，默认 5Hz）；远程调用要省着用
        let ovHzRaw = ud.object(forKey: "qcOvHz") == nil ? 5.0 : ud.double(forKey: "qcOvHz")
        let ovHz = max(1.0, min(60.0, ovHzRaw))
        let nowOv = CACurrentMediaTime()
        if nowOv - lastOvPush < 1.0 / ovHz { return }
        lastOvPush = nowOv
        guard let proc = laramgr.shared.sbProc, laramgr.shared.rcready, ovReady else {
            requestOverlay()
            return
        }
        let onlyEnemy = ud.bool(forKey: "qcOnlyEnemy")
        let maxDist = ud.double(forKey: "qcMaxDist")
        var rects: [Float] = []
        rects.reserveCapacity(boxes.count * 4)
        let sc = Float(screenScale > 0 ? screenScale : 3.0)
        for b in boxes {
            if onlyEnemy && !b.enemy { continue }
            if maxDist > 0 && b.dist > maxDist { continue }
            rects.append(Float(b.rect.minX) / sc)
            rects.append(Float(b.rect.minY) / sc)
            rects.append(Float(b.rect.width) / sc)
            rects.append(Float(b.rect.height) / sc)
        }
        if rects == lastRects { return }
        lastRects = rects
        let cnt = Int32(rects.count / 4)
        _ = qz_ov_update(proc, ovHandle, rects, cnt)
    }

    private func requestOverlay() {
        if ovReady { return }
        let now = CACurrentMediaTime()
        if now - lastOverlayTry < 3 { return }
        lastOverlayTry = now
        DispatchQueue.main.async {
            let m = laramgr.shared
            guard m.dsready else { return }
            if m.rcready, let proc = m.sbProc {
                let h = qz_ov_create(proc, 32)
                if h != 0 {
                    self.ovHandle = h
                    self.ovReady = true
                    self.detail = "悬浮窗已挂上（看游戏画面）"
                } else {
                    self.detail = "悬浮窗创建失败（远端没回话）"
                }
            } else if !m.rcrunning {
                self.detail = "正在连 SpringBoard（RemoteCall）…"
                print("[ov] rcinit call ds=\(m.dsready) rc=\(m.rcready) run=\(m.rcrunning)")
                m.rcinit(process: "SpringBoard") { ok in
                    if ok { self.lastOverlayTry = 0 } else {
                        DispatchQueue.main.async { self.detail = "RemoteCall 初始化失败（见日志）" }
                    }
                }
            }
        }
    }

    private func resetGame() {
        pid = 0
        pmap = 0
        base = 0
        DispatchQueue.main.async { self.gamePid = 0 }
    }

    // MARK: 解析

    static func gameRunning() -> Bool {
        let list = qzListProcesses()
        if list.contains(where: { $0.name.lowercased().hasPrefix("shadowtracker") }) { return true }
        if list.isEmpty, laramgr.shared.dsready {
            var buf = [CChar](repeating: 0, count: 64)
            var p: Int32 = 0
            qz_krw_verbose(0)
            let hit = qz_find_game_proc(&p, &buf, Int32(buf.count))
            qz_krw_verbose(1)
            return hit == 1 && p > 0
        }
        return false
    }

    func diagnosticsText() -> String {
        let all = QZCheatEngine.tailLines(bytes: 256 * 1024)
        let keys = ["SOCKET_CARRIER", "PTOV", "MTE", "socket", "carrier", "载体", "KRW_ERROR", "BAND_GUARD", "SLIDE", "libkrw", "remote call", "RemoteCall", "rcinit", "(rc", "rc.term"]
        let hits = all.filter { line in
            if line.contains("kread T=") || line.contains("model file") || line.contains("model load ret") || line.contains("kr clone") || line.contains("model load rotate") || line.contains("rotated daemon") { return false }
            return keys.contains { line.contains($0) }
        }
        let head = "carrier=\(carrier) pid=\(gamePid) hit=\(hitCount) loads=\(ds_krw_load_count())"
        return ([head] + Array(hits.suffix(120))).joined(separator: "\n")
    }

    static func tailLines(bytes: UInt64) -> [String] {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let url = docs.appendingPathComponent("lara.log")
        guard let fh = try? FileHandle(forReadingFrom: url) else { return [] }
        defer { try? fh.close() }
        let size = (try? fh.seekToEnd()) ?? 0
        let start = size > bytes ? size - bytes : 0
        try? fh.seek(toOffset: start)
        let data = (try? fh.readToEnd()) ?? Data()
        guard let text = String(data: data, encoding: .utf8) else { return [] }
        return text.split(separator: "\n").map(String.init)
    }

    static func hexAddr(_ line: String) -> UInt64? {
        guard let r = line.range(of: " 0x") else { return nil }
        let rest = line[r.upperBound...]
        let digits = rest.prefix(16).prefix { $0.isHexDigit }
        guard digits.count >= 6 else { return nil }
        return UInt64(digits, radix: 16)
    }

    static func token(_ line: String, key: String, enders: String = " ") -> String? {
        guard let r = line.range(of: key) else { return nil }
        let rest = line[r.upperBound...]
        let stop = rest.firstIndex(where: { $0 == " " || $0 == ")" || enders.contains($0) }) ?? rest.endIndex
        return String(rest[..<stop])
    }

    static func parse(lines all: [String], screenW: Double, screenH: Double) -> (boxes: [QZBox], note: String) {
        // 只取最近一次扫描块：最后一个 [one] === 一键扫描 === 之后
        var start = 0
        for i in all.indices where all[i].hasPrefix("[one] === 一键扫描 ===") { start = i }
        let lines = all.count > start ? Array(all[start...]) : []

        var infos: [UInt64: OneInfo] = [:]
        var selfTeam: Int32 = -1
        var total = 0
        var w2s: [(UInt64, Double, CGPoint)] = []

        for line in lines {
            if line.hasPrefix("[one] 人["), let addr = hexAddr(line) {
                var info = OneInfo()
                info.isSelf = line.contains("[我]")
                if let r = line.range(of: "名="), let e = line.range(of: " HP=", range: r.upperBound..<line.endIndex) {
                    info.name = String(line[r.upperBound..<e.lowerBound])
                }
                if let hp = token(line, key: "HP=") {
                    let parts = hp.split(separator: "/")
                    if parts.count == 2 {
                        info.hp = Double(parts[0]) ?? 0
                        info.hpMax = Double(parts[1]) ?? 0
                    }
                }
                if let t = token(line, key: "队ID=") { info.team = Int32(t) ?? -1 }
                if let d = token(line, key: "距=", enders: "m") { info.dist = Double(d) ?? 0 }
                if let s = token(line, key: "态=") { info.state = Int32(s) ?? 0 }
                infos[addr] = info
                total += 1
                if info.isSelf { selfTeam = info.team }
            } else if line.hasPrefix("[w2s] 人["), line.contains("屏幕内"), let addr = hexAddr(line) {
                guard let r = line.range(of: "屏=(") else { continue }
                let rest = line[r.upperBound...]
                guard let close = rest.firstIndex(of: ")") else { continue }
                let parts = rest[..<close].split(separator: ",")
                guard parts.count == 2,
                      let x = Double(parts[0].trimmingCharacters(in: .whitespaces)),
                      let y = Double(parts[1].trimmingCharacters(in: .whitespaces)) else { continue }
                if x < 0 || y < 0 || x > screenW || y > screenH { continue }
                let dist = Double(token(line, key: "距=", enders: "m") ?? "") ?? 0
                w2s.append((addr, dist, CGPoint(x: x, y: y)))
            }
        }

        var boxes: [QZBox] = []
        boxes.reserveCapacity(w2s.count)
        for (addr, dist, pt) in w2s {
            let info = infos[addr] ?? OneInfo()
            let d = info.dist > 0 ? info.dist : dist
            let h = max(60.0, min(240.0, 6000.0 / max(d, 8.0)))
            let w = max(30.0, h * 0.45)
            let rect = CGRect(x: pt.x - w / 2, y: pt.y - h, width: w, height: h)
            let enemy = !info.isSelf && (selfTeam < 0 || info.team != selfTeam)
            boxes.append(QZBox(id: addr, rect: rect, name: info.name,
                               hp: info.hp, hpMax: info.hpMax, dist: d,
                               enemy: enemy, isSelf: info.isSelf, team: info.team))
        }
        boxes.sort { $0.dist < $1.dist }
        let note = "扫到 \(total) 人 · 屏内 \(boxes.count) 人"
        return (boxes, note)
    }
}
