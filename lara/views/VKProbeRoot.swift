import SwiftUI
import Combine

/// VAN 最小探针：一步一步试「SpringBoard 会话 → JS 画框」
struct VKProbeRoot: View {
    @StateObject private var eng = QZCheatEngine()
    @State private var tip = "未开始"
    @State private var tail = ""
    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 14) {
            Text("VAN · 探针").font(.system(size: 28, weight: .heavy))
            Text(tip).font(.system(size: 14)).foregroundColor(.orange)

            Text("内核状态: \(eng.status)").font(.system(size: 12))

            Button {
                NSLog("[vkprobe] step0 注入内核")
                tip = "⓪ 注入内核中…"
                eng.start()
            } label: { label("⓪ 注入内核") }

            Button {
                step1()
            } label: { label("① 只建 SpringBoard 会话（不画）") }

            Button {
                step2()
            } label: { label("② 会话 + JS 画框") }

            Button {
                qz_overlay_stop()
                tip = "已停"
            } label: { label("③ 停掉") }

            Button {
                UIPasteboard.general.string = globallogger.allLogText()
                tip = "日志已复制到剪贴板"
            } label: { label("④ 复制日志") }

            ScrollView {
                Text(tail)
                    .font(.system(size: 10, design: .monospaced))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
            }
            .background(Color.black.opacity(0.25))
        }
        .padding(16)
        .preferredColorScheme(.dark)
        .onReceive(tick) { _ in
            let all = globallogger.allLogText()
            tail = all.count > 3000 ? String(all.suffix(3000)) : all
        }
    }

    private func label(_ s: String) -> some View {
        Text(s)
            .font(.system(size: 16, weight: .bold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.purple.opacity(0.75))
            .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func step1() {
        tip = "① 正在建会话…"
        NSLog("[vkprobe] step1 rcinit SpringBoard")
        laramgr.shared.rcinit(process: "SpringBoard") { ok in
            DispatchQueue.main.async { tip = ok ? "① 会话 OK（不重启就过）" : "① 会话失败" }
        }
    }

    private func step2() {
        tip = "② 正在跑 JS…"
        NSLog("[vkprobe] step2 qz_overlay_start")
        let sw = UIScreen.main.bounds.width
        let sh = UIScreen.main.bounds.height
        let ok = qz_overlay_start_with_size(Double(sw), Double(sh), Double(UIScreen.main.scale))
        tip = ok ? "② JS 已发（看日志 [qz] window）" : "② JS 起步失败"
    }
}
