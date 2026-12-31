import UIKit
//
//  KernelHomeView.swift
//  Van-内核 v1.1.4 —— 首页 = 刷入内核页
//

import SwiftUI

struct KernelHomeView: View {
    @StateObject private var model = VKKernelModel()
    @StateObject private var reader = VKGameReader()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 12) {
                header
                deviceCard
                mainButton
                checkCard
                previewCard
                exitCard
                historyCard
            }
            .padding(16)
        }
        .background(Color(red: 0.055, green: 0.06, blue: 0.09).ignoresSafeArea())
        .preferredColorScheme(.dark)
        .onAppear {
            if let d = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
                vk_log_capture_init(d.appendingPathComponent("vk.log").path)
            }
            model.bootstrap(); model.refreshOffsets(); VKKeepAlive.shared.warmup()
        }
        .onChange(of: model.ready) { ok in
            if ok { reader.start(); VKKeepAlive.shared.setActiveKernel(true) }
            else { reader.stop(); VKKeepAlive.shared.setActiveKernel(false) }
        }
        .onChange(of: scenePhase) { ph in
            if ph == .background {
                // 后台保活：静音音频循环 + beginBackgroundTask（读取/绘制不断）
                VKKeepAlive.shared.enterBackground()
            } else if ph == .active {
                // 回前台自动续：保活再播一次；reader 停了就重新拉起（start 幂等）
                VKKeepAlive.shared.warmup()
                if model.ready && !reader.running {
                    reader.start()
                    VKKeepAlive.shared.note("回前台续跑：reader.start()（重新拉起读取）")
                } else {
                    VKKeepAlive.shared.note("回前台：reader.running=\(reader.running) ready=\(model.ready)")
                }
            }
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Van-内核").font(.system(size: 26, weight: .heavy)).foregroundColor(.white)
            Text("v1.1.4").font(.system(size: 13, weight: .semibold)).foregroundColor(.gray)
            Spacer()
            Button("复制日志") {
                UIPasteboard.general.string = model.copyLogText(reader: reader)
                model.tip = "日志已复制到剪贴板（[rd]/[exit]/内核）"
            }
            .font(.system(size: 11, weight: .semibold))
            .foregroundColor(.white)
            .padding(.horizontal, 8).padding(.vertical, 5)
            .background(Color.white.opacity(0.12))
            .cornerRadius(7)
            Button("清除跳过记录") {
                model.clearSkips()
                model.tip = "已清除跳过记录，可重新尝试开启内核"
            }
            .font(.system(size: 11))
            .foregroundColor(.gray)
        }
    }

    private var deviceCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("机型 / 系统").font(.system(size: 12, weight: .bold)).foregroundColor(.white)
                Spacer()
                Text(model.deviceLine).font(.system(size: 12, design: .monospaced)).foregroundColor(.gray)
            }
            HStack(alignment: .top, spacing: 6) {
                Text(model.tableOK ? "✅" : "❌").font(.system(size: 13))
                Text(model.tableLine)
                    .font(.system(size: 11))
                    .foregroundColor(model.tableOK ? .green.opacity(0.85) : .red.opacity(0.9))
            }
            HStack(alignment: .top, spacing: 6) {
                Text(model.offsetsOK ? "✅" : "❌").font(.system(size: 13))
                Text(model.offsetsLine)
                    .font(.system(size: 11))
                    .foregroundColor(model.offsetsOK ? .green.opacity(0.85) : .red.opacity(0.9))
            }
            HStack(alignment: .top, spacing: 6) {
                Text(model.rcOK ? "✅" : "❌").font(.system(size: 13))
                Text(model.rcLine)
                    .font(.system(size: 11))
                    .foregroundColor(model.rcOK ? .green.opacity(0.85) : .red.opacity(0.9))
            }
            if !model.cacheLine.isEmpty {
                HStack(alignment: .top, spacing: 6) {
                    Text("🗂").font(.system(size: 11))
                    Text(model.cacheLine).font(.system(size: 10)).foregroundColor(.gray)
                }
            }
            if !model.autoLine.isEmpty {
                HStack(alignment: .top, spacing: 6) {
                    Text(model.autoLine.hasPrefix("自动偏移 ✅") ? "🧮" : "⚠️").font(.system(size: 11))
                    Text(model.autoLine).font(.system(size: 9, design: .monospaced)).foregroundColor(.gray)
                }
            }
            if !model.remoteLine.isEmpty {
                HStack(alignment: .top, spacing: 6) {
                    Text("🔄").font(.system(size: 11))
                    Text(model.remoteLine).font(.system(size: 10)).foregroundColor(.gray)
                }
            }
            HStack(spacing: 8) {
                Button(model.refreshing ? "联网更新中…" : "联网更新偏移表") { model.refreshOffsets() }
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Color.white.opacity(0.10))
                    .cornerRadius(8)
                    .disabled(model.refreshing)
                Spacer()
            }
            HStack(alignment: .top, spacing: 6) {
                Text(model.ready ? "✅" : "❓").font(.system(size: 13))
                Text(model.ready ? "内核已开启" : "内核未开启")
                    .font(.system(size: 11)).foregroundColor(.gray)
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.05))
        .cornerRadius(12)
    }

    private var mainButton: some View {
        VStack(spacing: 6) {
            Button { model.startKernel() } label: {
                HStack(spacing: 8) {
                    Image(systemName: model.ready ? "checkmark.shield.fill" : "bolt.fill")
                    Text(model.injecting ? "开启内核中…" : (model.ready ? "内核已开启 ✓" : "开启内核"))
                        .font(.system(size: 19, weight: .heavy))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(model.ready ? Color.green.opacity(0.55) :
                              (model.tableOK ? Color.accentColor.opacity(model.injecting ? 0.4 : 0.85)
                                             : Color.gray.opacity(0.35)))
                )
            }
            .buttonStyle(.plain)
            .disabled(model.injecting || !model.tableOK)

            Text(model.tip)
                .font(.system(size: 11))
                .foregroundColor(.orange)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)

            Button {
                if model.skipIds.contains("overlay.try") {
                    model.tip = "上次崩在 overlay.try → 已自动跳过（先点「清除跳过记录」再试）"
                    return
                }
                model.beginAttempt("overlay.try")
                model.tip = "上屏 1/2：解析 RemoteCall 布局 + 自检（不写内存）…"
                DispatchQueue.global(qos: .userInitiated).async {
                    // 阶段 1：只解析布局（不写内存、不建窗）
                    let pre = qz_target_layout_check()
                    if pre < 0 {
                        DispatchQueue.main.async {
                            model.endAttempt()
                            model.tip = "上屏 1/2 失败 rc=\(pre)（布局解析/自检未过，未写内存）"
                        }
                        return
                    }
                    DispatchQueue.main.async {
                        model.tip = "上屏 2/2：布局 OK（SpringBoard pid=\(pre)），开始 RemoteCall…"
                        VKOverlayFeed.shared.start(reader: reader)
                    }
                    let rc = qz_term_overlay_run()
                    DispatchQueue.main.async {
                        VKOverlayFeed.shared.stop()
                        model.endAttempt()
                        model.tip = rc == 0 ? "上屏：RemoteCall demo 成功（看屏幕）" : "上屏 2/2 失败 rc=\(rc)（看日志/复制日志）"
                    }
                }
            } label: {
                Text("试上屏（RemoteCall demo）")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.green.opacity(model.ready ? 0.6 : 0.2)))
            }
            .buttonStyle(.plain)
            .disabled(!model.ready)

            Button {
                model.safeExit(reason: "手动") { reader.stop() }
            } label: {
                Text("安全退出")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.red.opacity(model.injecting || model.ready ? 0.6 : 0.2)))
            }
            .buttonStyle(.plain)
            .disabled(!(model.injecting || model.ready))
        }
    }

    private var previewCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("App 内预览（只验读取，不碰 SpringBoard）").font(.system(size: 12, weight: .bold)).foregroundColor(.white)
                Spacer()
                Text(String(format: "人数 %d · %.0f fps · %@", reader.boxes.count, reader.fps,
                            reader.state == 2 ? "对局" : (reader.state == 1 ? "大厅" : "未读")))
                    .font(.system(size: 10, design: .monospaced)).foregroundColor(.gray)
            }
            GeometryReader { geo in
                ZStack(alignment: .topLeading) {
                    Rectangle().fill(Color.black.opacity(0.45))
                    let k = geo.size.width / reader.screenW
                    ForEach(reader.boxes) { b in
                        Rectangle().stroke(b.enemy ? Color.green : Color.yellow, lineWidth: 1.5)
                            .frame(width: max(2, b.w * k), height: max(2, b.h * k))
                            .offset(x: b.sx * k, y: b.sy * k)
                        Rectangle().fill(Color.red)
                            .frame(width: 3, height: max(2, b.h * k * min(1, b.hp / 100.0)))
                            .offset(x: b.sx * k - 5, y: b.sy * k + max(2, b.h * k) * (1 - min(1, b.hp / 100.0)))
                        Text(String(format: "%@ %.0fm", b.name, b.dist))
                            .font(.system(size: 8)).foregroundColor(.white)
                            .offset(x: b.sx * k, y: b.sy * k - 10)
                    }
                }
            }
            .frame(height: 200)
            .cornerRadius(8)
            Text(reader.line).font(.system(size: 10)).foregroundColor(.gray)
            if let l = reader.log.last { Text(l).font(.system(size: 9, design: .monospaced)).foregroundColor(.gray.opacity(0.8)) }
        }
        .padding(12)
        .background(Color.white.opacity(0.05))
        .cornerRadius(12)
    }

    private var exitCard: some View {
        Group {
            if !model.exitLine.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    Text("安全退出日志").font(.system(size: 11, weight: .bold)).foregroundColor(.gray)
                    Text(model.exitLine).font(.system(size: 8, design: .monospaced)).foregroundColor(.gray)
                }
                .padding(10)
                .background(Color.white.opacity(0.04))
                .cornerRadius(10)
            }
        }
    }

    private var checkCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("内核自检（4 项全绿才算成功）").font(.system(size: 12, weight: .bold)).foregroundColor(.white)
            if model.checks.isEmpty {
                Text("开启内核后自动跑：kread 魔数 / kwrite 写回 / KASLR / socket 载体")
                    .font(.system(size: 11)).foregroundColor(.gray)
            } else {
                ForEach(model.checks) { c in
                    HStack(alignment: .top, spacing: 6) {
                        Text(c.ok ? "✅" : "❌").font(.system(size: 13))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(c.title).font(.system(size: 12, weight: .semibold)).foregroundColor(.white)
                            Text(c.detail).font(.system(size: 10, design: .monospaced)).foregroundColor(.gray)
                        }
                        Spacer()
                    }
                }
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.05))
        .cornerRadius(12)
    }

    private var historyCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("上次失败记录").font(.system(size: 11, weight: .bold)).foregroundColor(.gray)
            if model.history.isEmpty {
                Text("无").font(.system(size: 10)).foregroundColor(.gray.opacity(0.6))
            } else {
                ForEach(Array(model.history.suffix(4)), id: \.self) { h in
                    Text(h).font(.system(size: 9)).foregroundColor(.gray)
                }
            }
        }
        .padding(10)
        .background(Color.white.opacity(0.04))
        .cornerRadius(10)
    }
}
