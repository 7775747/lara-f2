import SwiftUI
import Combine

/// 新界面 —— 只为「SpringBoard dylib 注入器」这一个项目做
struct VKInjectRoot: View {
    @StateObject private var eng = QZCheatEngine()
    @State private var logTail = "（还没有日志）"
    @State private var tip = "—"
    @State private var probing = false
    @State private var exportURL: URL?

    private let tick = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.07, green: 0.055, blue: 0.14),
                                    Color(red: 0.03, green: 0.03, blue: 0.07)],
                           startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Van · 注入器").font(.system(size: 30, weight: .heavy)).foregroundColor(.white)
                    Text("SpringBoard dylib 注入项目 · iPhone19,2 / 24A446").font(.footnote).foregroundColor(.white.opacity(0.55))

                    VStack(alignment: .leading, spacing: 8) {
                        kv("内核", eng.phase == .idle ? "未注入" : "已注入")
                        kv("引擎状态", eng.status)
                        kv("说明", eng.detail)
                        kv("载体", eng.carrier)
                        kv("提示", tip)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                    bigButton("① 注入内核（一键）", color: Color(red: 0.49, green: 0.34, blue: 1.0)) {
                        NSLog("[van] 点：注入内核")
                        eng.start()
                    }
                    bigButton("② 探针：SpringBoard csflags", color: Color(red: 0.20, green: 0.55, blue: 0.85)) {
                        guard !probing else { return }
                        probing = true
                        tip = "探针跑着…"
                        DispatchQueue.global().async {
                            let r = qz_sb_probe()
                            DispatchQueue.main.async {
                                probing = false
                                tip = r == 0 ? "探针跑完，看下面 [probe] 行" : "探针失败（\(r)）"
                            }
                        }
                    }
                    bigButton("③ 关掉 SpringBoard 的 REQUIRE_LV", color: Color(red: 0.75, green: 0.35, blue: 0.15)) {
                        DispatchQueue.global().async {
                            let r = qz_sb_lv_off()
                            DispatchQueue.main.async { tip = r == 0 ? "REQUIRE_LV 已清 ✓" : "清 REQUIRE_LV 失败（\(r)）" }
                        }
                    }
                    bigButton("⑥ 页表探针（只读）", color: Color(red: 0.25, green: 0.45, blue: 0.65)) {
                        DispatchQueue.global().async {
                            krw_pmap_probe()
                            DispatchQueue.main.async { tip = "页表探针跑完，看 [pmapP] 行" }
                        }
                    }
                    bigButton("④ 停止 / 安全退出", color: Color(red: 0.45, green: 0.25, blue: 0.35)) {
                        NSLog("[van] 点：停止")
                        eng.safeDisconnect()
                        tip = "已停"
                    }
                    bigButton("⑤ 一键导出日志", color: Color(red: 0.15, green: 0.42, blue: 0.32)) {
                        let text = globallogger.allLogText()
                        NSLog("[van] 点：一键导出日志 %d 字节", text.count)
                        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
                        let url = dir.appendingPathComponent("van_log.txt")
                        try? text.write(to: url, atomically: true, encoding: .utf8)
                        UIPasteboard.general.string = text
                        exportURL = url
                        tip = "日志已存 & 已复制（\(text.count) 字节）"
                    }
                    if let u = exportURL {
                        ShareLink(item: u) {
                            Text("分享 / 保存日志文件")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color.white.opacity(0.12))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("日志（最新）").font(.caption).foregroundColor(.white.opacity(0.5))
                        Text(logTail)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(.white.opacity(0.85))
                            .textSelection(.enabled)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.black.opacity(0.45))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .padding(20)
            }
        }
        .onReceive(tick) { _ in
            let all = globallogger.allLogText()
            logTail = all.count > 3000 ? String(all.suffix(3000)) : all
        }
        .preferredColorScheme(.dark)
    }

    private func kv(_ k: String, _ v: String) -> some View {
        HStack(alignment: .top) {
            Text(k).font(.system(size: 13)).foregroundColor(.white.opacity(0.5)).frame(width: 70, alignment: .leading)
            Text(v).font(.system(size: 13, weight: .medium)).foregroundColor(.white)
            Spacer(minLength: 0)
        }
    }

    private func bigButton(_ title: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(color)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}
