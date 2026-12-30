import SwiftUI
import Combine

/// Van 内核 · 注入器主界面（外挂风格）
struct VKInjectRoot: View {
    @StateObject private var eng = QZCheatEngine()
    @State private var logTail = "（还没有日志）"
    @State private var tip = "等待操作"
    @State private var probing = false
    @State private var exportURL: URL?

    private let tick = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()

    private let bg0 = Color(red: 0.05, green: 0.03, blue: 0.10)
    private let bg1 = Color(red: 0.10, green: 0.04, blue: 0.18)
    private let accent = Color(red: 0.62, green: 0.36, blue: 1.0)
    private let gold = Color(red: 1.0, green: 0.78, blue: 0.3)

    var body: some View {
        ZStack {
            LinearGradient(colors: [bg1, bg0], startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
            ScrollView {
                VStack(spacing: 14) {
                    header
                    statusCard
                    mainButtons
                    probeButtons
                    logCard
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
            }
        }
        .onReceive(tick) { _ in
            let all = globallogger.allLogText()
            logTail = all.count > 4000 ? String(all.suffix(4000)) : all
        }
        .preferredColorScheme(.dark)
    }

    // MARK: 头部
    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 14).fill(
                    LinearGradient(colors: [accent, gold], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 46, height: 46)
                Text("V").font(.system(size: 26, weight: .black)).foregroundColor(.black)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("VAN · 内核").font(.system(size: 22, weight: .heavy)).foregroundColor(.white)
                Text("iPhone19,2 · 24A446 · 内核绘制").font(.system(size: 11)).foregroundColor(.white.opacity(0.45))
            }
            Spacer()
            Text(eng.phase == .idle ? "未注入" : "已注入")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(eng.phase == .idle ? .white.opacity(0.5) : .green)
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(Color.white.opacity(0.08))
                .clipShape(Capsule())
        }
    }

    // MARK: 状态卡
    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            kv("内核", eng.phase == .idle ? "○ 未注入" : "● 已注入")
            kv("引擎", eng.status)
            kv("提示", tip)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.08), lineWidth: 1))
    }

    // MARK: 主按钮
    private var mainButtons: some View {
        VStack(spacing: 10) {
            bigButton("⚡️  注入内核 · 一键开启", color: accent) {
                NSLog("[van] 点：注入内核")
                eng.start()
            }
            bigButton("⏹  停止 / 安全退出", color: Color(red: 0.35, green: 0.18, blue: 0.25)) {
                NSLog("[van] 点：停止")
                eng.safeDisconnect()
                tip = "已停"
            }
        }
    }

    // MARK: 探针按钮
    private var probeButtons: some View {
        VStack(spacing: 8) {
            sectionTitle("调试 / 探针")
            rowButton("② 探针：SpringBoard csflags") {
                guard !probing else { return }
                probing = true
                tip = "探针跑着…"
                DispatchQueue.global().async {
                    let r = qz_sb_probe()
                    DispatchQueue.main.async { probing = false; tip = r == 0 ? "csflags 探针完" : "失败(\(r))" }
                }
            }
            rowButton("③ 关掉 SpringBoard 的 REQUIRE_LV") {
                DispatchQueue.global().async {
                    let r = qz_sb_lv_off()
                    DispatchQueue.main.async { tip = r == 0 ? "REQUIRE_LV 已清 ✓" : "失败(\(r))" }
                }
            }
            rowButton("⑥ 页表探针（只读）") {
                DispatchQueue.global().async {
                    krw_pmap_probe()
                    DispatchQueue.main.async { tip = "页表探针跑完，看 [pmapP]" }
                }
            }
            rowButton("⑤ 一键导出日志") { exportLog() }
            if let u = exportURL {
                ShareLink(item: u) {
                    Text("分享 / 保存日志文件")
                        .font(.system(size: 14, weight: .semibold)).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 11)
                        .background(Color.white.opacity(0.10))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
    }

    private func exportLog() {
        let text = globallogger.allLogText()
        NSLog("[van] 点：一键导出日志 %d 字节", text.count)
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let url = dir.appendingPathComponent("van_log.txt")
        try? text.write(to: url, atomically: true, encoding: .utf8)
        UIPasteboard.general.string = text
        exportURL = url
        tip = "日志已存 & 已复制（\(text.count) 字节）"
    }

    // MARK: 日志
    private var logCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            sectionTitle("日志")
            Text(logTail)
                .font(.system(size: 10, design: .monospaced))
                .foregroundColor(.white.opacity(0.8))
                .textSelection(.enabled)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.black.opacity(0.45))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    // MARK: 小工具
    private func sectionTitle(_ s: String) -> some View {
        HStack(spacing: 6) {
            Rectangle().fill(accent).frame(width: 3, height: 12)
            Text(s).font(.system(size: 12, weight: .semibold)).foregroundColor(.white.opacity(0.7))
            Spacer()
        }
    }

    private func kv(_ k: String, _ v: String) -> some View {
        HStack(alignment: .top) {
            Text(k).font(.system(size: 12)).foregroundColor(.white.opacity(0.45)).frame(width: 34, alignment: .leading)
            Text(v).font(.system(size: 13, weight: .medium)).foregroundColor(.white)
            Spacer(minLength: 0)
        }
    }

    private func bigButton(_ title: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.system(size: 17, weight: .heavy)).foregroundColor(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 15)
                .background(LinearGradient(colors: [color, color.opacity(0.75)], startPoint: .top, endPoint: .bottom))
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .shadow(color: color.opacity(0.5), radius: 8, x: 0, y: 3)
        }.buttonStyle(.plain)
    }

    private func rowButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.system(size: 14, weight: .medium)).foregroundColor(.white.opacity(0.92))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 14).padding(.vertical, 11)
                .background(Color.white.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 11))
        }.buttonStyle(.plain)
    }
}
