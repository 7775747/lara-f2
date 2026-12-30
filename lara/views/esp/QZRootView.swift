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
    case home, draw, loot, settings, preview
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
                    Button { page = .settings } label: {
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

                VKMenuRow(icon: "scope", title: "绘制功能", sub: "名字 / 血条 / 距离 / 只画敌人") { page = .draw }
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

struct QZDrawOptions: View {
    @ObservedObject var eng: QZCheatEngine
    @AppStorage("qcShowName") private var showName = true
    @AppStorage("qcShowHP") private var showHP = true
    @AppStorage("qcShowDist") private var showDist = true
    @AppStorage("qcShowHpPct") private var showHpPct = false
    @AppStorage("qcOnlyEnemy") private var onlyEnemy = false
    @AppStorage("qcShowSelf") private var showSelf = true
    @AppStorage("qcMaxDist") private var maxDist = 0.0

    private var distSel: Binding<Int> {
        Binding(get: { Int(maxDist) }, set: { maxDist = Double($0) })
    }

    var body: some View {
        VStack(spacing: 12) {
            VKCard(title: "显示内容") {
                VStack(spacing: 12) {
                    VKToggleRow(title: "名字", isOn: $showName)
                    VKToggleRow(title: "血条", isOn: $showHP)
                    VKToggleRow(title: "距离", isOn: $showDist)
                    VKToggleRow(title: "血量百分比", isOn: $showHpPct)
                    VKToggleRow(title: "只画敌人", isOn: $onlyEnemy)
                    VKToggleRow(title: "显示自己", isOn: $showSelf)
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
            let c: Color
            switch theme {
            case 0: c = Color(red: 0.45, green: 1.0, blue: 0.45)
            case 1: c = Color(red: 0.40, green: 0.80, blue: 1.0)
            case 2: c = Color(red: 0.70, green: 0.50, blue: 1.0)
            default: c = Color(red: 1.0, green: 0.75, blue: 0.25)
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
            ctx.stroke(p, with: .color(c.opacity(alpha)), lineWidth: lw)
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
            let c: Color
            switch hpColorIdx {
            case 0: c = Color(red: 1.0, green: 0.28, blue: 0.28)
            case 1: c = Color(red: 0.35, green: 1.0, blue: 0.45)
            case 2: c = Color(red: 1.0, green: 0.85, blue: 0.25)
            case 3: c = Color(red: 0.45, green: 0.75, blue: 1.0)
            default: c = .white
            }
            let hpc = c.opacity(max(0.2, min(1.0, hpAlpha)))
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

struct QZDrawSettings: View {
    @AppStorage("qcBoxStyle") private var boxStyle = 0
    @AppStorage("qcTheme") private var theme = 0
    @AppStorage("qcBoxMat") private var boxMat = 0
    @AppStorage("qcOutline") private var boxOutline = true
    @AppStorage("qcLineW") private var lineW = 1.6
    @AppStorage("qcOpacity") private var opacity = 1.0
    @AppStorage("qcTextSize") private var textSize = 9.0
    @AppStorage("qcFps") private var fps = 30.0
    @AppStorage("qcHpStyle") private var hpStyle = 0
    @AppStorage("qcHpColor") private var hpColorIdx = 0
    @AppStorage("qcHpThick") private var hpThick = 3.0
    @AppStorage("qcHpAlpha") private var hpAlpha = 1.0

    private var fpsSel: Binding<Int> {
        Binding(get: { Int(fps) }, set: { fps = Double($0) })
    }

    var body: some View {
        VStack(spacing: 12) {
            VKCard(title: "框样式") {
                VStack(spacing: 8) {
                    VKChips(items: [("方框", 0), ("四角", 1), ("圆角", 2)], sel: $boxStyle)
                    HStack(spacing: 6) {
                        ForEach(0..<3, id: \.self) { i in
                            VStack(spacing: 3) {
                                QZSampleBox(styleIdx: i)
                                Text(["方框", "四角", "圆角"][i]).font(.system(size: 10)).foregroundColor(VK.dim)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(boxStyle == i ? Color.white.opacity(0.12) : Color.clear))
                        }
                    }
                }
            }
            VKCard(title: "主题色") {
                VKChips(items: [("荧光绿", 0), ("冰蓝", 1), ("电紫", 2), ("琥珀", 3)], sel: $theme)
            }
            VKCard(title: "框材质") {
                VKChips(items: [("实线", 0), ("霓虹", 1), ("玻璃", 2), ("双线", 3)], sel: $boxMat)
            }
            VKToggleRowCard(title: "描边（黑边衬底，更清楚）", isOn: $boxOutline)
            VKCard(title: "细调") {
                VStack(spacing: 12) {
                    HStack {
                        Text("线宽").font(.system(size: 14)).foregroundColor(.white.opacity(0.9))
                        Spacer()
                        Text(String(format: "%.1f", lineW)).font(.system(size: 12, design: .monospaced)).foregroundColor(VK.dim)
                    }
                    Slider(value: $lineW, in: 1...3, step: 0.2).accentColor(VK.accent)
                    HStack {
                        Text("透明度").font(.system(size: 14)).foregroundColor(.white.opacity(0.9))
                        Spacer()
                        Text(String(format: "%.0f%%", opacity * 100)).font(.system(size: 12, design: .monospaced)).foregroundColor(VK.dim)
                    }
                    Slider(value: $opacity, in: 0.3...1, step: 0.05).accentColor(VK.accent)
                    HStack {
                        Text("字号").font(.system(size: 14)).foregroundColor(.white.opacity(0.9))
                        Spacer()
                        Text(String(format: "%.0f", textSize)).font(.system(size: 12, design: .monospaced)).foregroundColor(VK.dim)
                    }
                    Slider(value: $textSize, in: 7...14, step: 1).accentColor(VK.accent)
                }
            }
            VKCard(title: "血量样式") {
                VStack(spacing: 8) {
                    VKChips(items: [("百分比", 0), ("圆环", 1), ("分段", 2)], sel: $hpStyle)
                    HStack(spacing: 6) {
                        ForEach(0..<3, id: \.self) { i in
                            VStack(spacing: 3) {
                                QZSampleHp(styleIdx: i)
                                Text(["百分比", "圆环", "分段"][i]).font(.system(size: 10)).foregroundColor(VK.dim)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(hpStyle == i ? Color.white.opacity(0.12) : Color.clear))
                        }
                    }
                }
            }
            VKCard(title: "血量颜色") {
                VKChips(items: [("红", 0), ("绿", 1), ("黄", 2), ("蓝", 3), ("白", 4)], sel: $hpColorIdx)
            }
            VKCard(title: "血量自定义") {
                VStack(spacing: 12) {
                    HStack {
                        Text("粗细").font(.system(size: 14)).foregroundColor(.white.opacity(0.9))
                        Spacer()
                        Text(String(format: "%.1f", hpThick)).font(.system(size: 12, design: .monospaced)).foregroundColor(VK.dim)
                    }
                    Slider(value: $hpThick, in: 2...8, step: 0.5).accentColor(VK.accent)
                    HStack {
                        Text("透明度").font(.system(size: 14)).foregroundColor(.white.opacity(0.9))
                        Spacer()
                        Text(String(format: "%.0f%%", hpAlpha * 100)).font(.system(size: 12, design: .monospaced)).foregroundColor(VK.dim)
                    }
                    Slider(value: $hpAlpha, in: 0.2...1, step: 0.05).accentColor(VK.accent)
                }
            }
            VKCard(title: "扫描帧率") {
                VKChips(items: [("30 帧", 30), ("60 帧", 60), ("120 帧", 120)], sel: fpsSel)
            }
        }
    }
}

struct VKToggleRowCard: View {
    let title: String
    @Binding var isOn: Bool
    var body: some View {
        VKCard {
            HStack {
                Text(title).font(.system(size: 14, weight: .medium)).foregroundColor(.white.opacity(0.9))
                Spacer()
                Toggle("", isOn: $isOn).labelsHidden().tint(VK.accent)
            }
        }
    }
}

struct QZPreview: View {
    @ObservedObject var eng: QZCheatEngine
    @AppStorage("qcOnlyEnemy") private var onlyEnemy = false
    @AppStorage("qcShowSelf") private var showSelf = true
    @AppStorage("qcBoxStyle") private var boxStyle = 0
    @AppStorage("qcTheme") private var theme = 0
    @AppStorage("qcOutline") private var boxOutline = true
    @AppStorage("qcLineW") private var lineW = 1.6
    @AppStorage("qcOpacity") private var opacity = 1.0
    @AppStorage("qcHpStyle") private var hpStyle = 0
    @AppStorage("qcHpColor") private var hpColorIdx = 0
    @AppStorage("qcHpThick") private var hpThick = 3.0
    @AppStorage("qcHpAlpha") private var hpAlpha = 1.0

    private var shown: [QZBox] {
        eng.hits.filter { b in
            if onlyEnemy && !b.enemy { return false }
            if !showSelf && b.isSelf { return false }
            return true
        }
    }

    private func color(_ b: QZBox) -> Color {
        if b.isSelf { return Color(red: 0.35, green: 0.80, blue: 1.0) }
        if !b.enemy { return Color(red: 1.0, green: 0.75, blue: 0.2) }
        switch theme {
        case 0: return Color(red: 0.45, green: 1.0, blue: 0.45)
        case 1: return Color(red: 0.40, green: 0.80, blue: 1.0)
        case 2: return Color(red: 0.70, green: 0.50, blue: 1.0)
        default: return Color(red: 1.0, green: 0.75, blue: 0.25)
        }
    }

    private var hpColor: Color {
        switch hpColorIdx {
        case 0: return Color(red: 1.0, green: 0.28, blue: 0.28)
        case 1: return Color(red: 0.35, green: 1.0, blue: 0.45)
        case 2: return Color(red: 1.0, green: 0.85, blue: 0.25)
        case 3: return Color(red: 0.45, green: 0.75, blue: 1.0)
        default: return .white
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
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.black.opacity(0.55))
                    Canvas { ctx, _ in
                        let lw = CGFloat(max(1.0, min(3.0, lineW)))
                        let alpha = max(0.25, min(1.0, opacity))
                        let t = CGFloat(max(2.0, min(8.0, hpThick)))
                        let hpc = hpColor.opacity(max(0.2, min(1.0, hpAlpha)))
                        for b in shown {
                            let x = CGFloat(b.rect.minX) * s
                            let y = CGFloat(b.rect.minY) * s
                            let bw = max(2.0, CGFloat(b.rect.width) * s)
                            let bh = max(2.0, CGFloat(b.rect.height) * s)
                            let r = CGRect(x: x, y: y, width: bw, height: bh)
                            let c = color(b).opacity(alpha)

                            // ---- 框 ----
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
                                let rr = RoundedRectangle(cornerRadius: boxStyle == 2 ? 6 : 0, style: .continuous)
                                boxPath = rr.path(in: r)
                            }
                            if boxOutline {
                                ctx.stroke(boxPath, with: .color(Color.black.opacity(0.55)), lineWidth: lw + 2.0)
                            }
                            ctx.stroke(boxPath, with: .color(c), lineWidth: lw)

                            // ---- 血条 ----
                            let f = max(0.0, min(1.0, b.hpMax > 0 ? b.hp / b.hpMax : 0.0))
                            let pct = Int((f * 100).rounded())
                            if hpStyle == 0 {
                                // 只有百分比
                                let tx = Text("\(pct)%").font(.system(size: 11, weight: .heavy)).foregroundColor(.white)
                                ctx.draw(tx, at: CGPoint(x: r.midX, y: r.minY - 9), anchor: .center)
                            } else if hpStyle == 1 {
                                // 圆环（中间是血量数字）
                                let d = max(20.0, t * 7.0)
                                let center = CGPoint(x: r.minX - d / 2 - 4, y: r.midY)
                                var bg = Path(); bg.addArc(center: center, radius: d / 2, startAngle: .degrees(-90), endAngle: .degrees(270), clockwise: false)
                                ctx.stroke(bg, with: .color(Color.black.opacity(0.5)), lineWidth: t + 2)
                                ctx.stroke(bg, with: .color(Color.white.opacity(0.25)), lineWidth: 1)
                                var prog = Path()
                                prog.addArc(center: center, radius: d / 2, startAngle: .degrees(-90),
                                            endAngle: .degrees(-90 + 360 * f), clockwise: false)
                                if f > 0.001 {
                                    ctx.stroke(prog, with: .color(hpc), style: StrokeStyle(lineWidth: t, lineCap: .round))
                                }
                                let tx = Text("\(pct)").font(.system(size: max(9.0, d * 0.34), weight: .heavy)).foregroundColor(.white)
                                ctx.draw(tx, at: center, anchor: .center)
                            } else {
                                // 分段式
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
                                    ctx.fill(Path(roundedRect: rr, cornerRadius: 1.5),
                                             with: .color(on ? hpc : Color.white.opacity(0.15)))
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
    @Published var screenW: Double = 2622
    @Published var screenH: Double = 1206
    @Published var gamePid: Int32 = 0
    @Published var carrier = "—"
    @Published var hitCount = 0
    @Published var lastNote = ""
    @Published var inMatch = false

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
                self.hitCount = boxes.count
                self.lastNote = "屏内 \(boxes.count) 人"
                if self.phase == .running {
                    self.status = "对局中 · 绘制中"
                    self.detail = "PID \(self.pid) · 屏内 \(boxes.count)"
                }
            } else {
                self.hits = []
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
