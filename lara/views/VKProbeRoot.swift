import SwiftUI
import Combine

/// VAN 探针 6.9.70：自检 + 自动选路 + Duo 远程调用（6.9.42–44 已验证路径）
/// ⓪ 注入内核（先过机型表自检） → ① Duo getpid 自检 → ② Duo 悬浮窗画框 → ③ 停 → ④ 复制日志
struct VKProbeRoot: View {
    @StateObject private var eng = QZCheatEngine()
    @ObservedObject private var mgr = laramgr.shared
    @ObservedObject private var reg = QZRegistry.shared
    @ObservedObject private var duo = QZDuoProbe.shared
    @State private var tip = "点 ⓪ 注入内核 → ① Duo 自检 → ② Duo 画框"
    @State private var tail = ""
    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 8) {
            Text("VAN · 探针 6.9.70").font(.system(size: 24, weight: .heavy))
            Text("\(QZDeviceCatalog.machine) / \(QZDeviceCatalog.build) · 内核:\(mgr.dsready ? "OK" : "—")")
                .font(.system(size: 11)).foregroundColor(.gray)
            Text(tip).font(.system(size: 13)).foregroundColor(.orange).multilineTextAlignment(.center)

            // 自检注册表
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("自检注册表").font(.system(size: 12, weight: .bold))
                    Spacer()
                    Button("全部自检") { reg.selfcheckAll(); tip = "已重新自检" }
                        .font(.system(size: 11))
                    Button("清跳过") {
                        reg.clearSkips()
                        QZDuoProbe.shared.reset()
                        reg.selfcheckAll()
                        tip = "已清除跳过记录 / 重置 Duo 自检"
                    }
                    .font(.system(size: 11))
                }
                ForEach(reg.features, id: \.id) { f in
                    featureRow(f)
                }
                if !reg.history.isEmpty {
                    Text("上次失败记录").font(.system(size: 10, weight: .bold)).padding(.top, 2)
                    ForEach(Array(reg.history.suffix(4)), id: \.self) { h in
                        Text(h).font(.system(size: 8)).foregroundColor(.gray)
                    }
                }
            }
            .padding(8)
            .background(Color.black.opacity(0.25))
            .cornerRadius(8)

            Button { step0() } label: { label("⓪ 注入内核") }
            Button { step1() } label: { label("① Duo 远程调用自检（getpid）") }
            Button { step1b() } label: { label("①b Duo 非主线程自检（实验，不挂主线程）") }
            Button { step2() } label: { label("② Duo 悬浮窗画框（3 个测试框）") }
            Button { step3() } label: { label("③ 停止绘制循环") }
            Button {
                UIPasteboard.general.string = globallogger.allLogText()
                tip = "日志已复制到剪贴板"
            } label: { label("④ 复制日志") }

            ScrollView {
                Text(tail)
                    .font(.system(size: 9, design: .monospaced))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
            }
            .background(Color.black.opacity(0.25))
        }
        .padding(12)
        .preferredColorScheme(.dark)
        .onAppear {
            QZRegistry.shared.recoverFromLastRun()
            QZRegistry.shared.registerBuiltins()
            let b = UIScreen.main.bounds
            qz_set_ov_geom(Double(min(b.width, b.height)), Double(max(b.width, b.height)), Double(UIScreen.main.scale))
            QZRegistry.shared.selfcheckAll()
        }
        .onChange(of: mgr.dsready) { ok in
            if ok {
                QZRegistry.shared.endAttempt()
                QZRegistry.shared.selfcheckAll()
                autoProbe()
            }
        }
        .onChange(of: mgr.dsfailed) { bad in
            if bad {
                QZRegistry.shared.endAttempt()
                tip = "⓪ 注入失败（看日志 [ds] 行）"
            }
        }
        .onReceive(tick) { _ in
            let all = globallogger.allLogText()
            tail = all.count > 3000 ? String(all.suffix(3000)) : all
        }
    }

    private func featureRow(_ f: QZFeature) -> some View {
        let v = reg.featureVerdicts[f.id] ?? QZVerdict.unknown("未自检")
        return HStack(alignment: .top, spacing: 5) {
            Text(v.symbol).font(.system(size: 12))
            VStack(alignment: .leading, spacing: 1) {
                Text(f.title).font(.system(size: 10, weight: .semibold))
                Text(v.text).font(.system(size: 9)).foregroundColor(.gray)
            }
            Spacer()
        }
    }

    private func label(_ s: String) -> some View {
        Text(s)
            .font(.system(size: 15, weight: .bold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 11)
            .background(Color.purple.opacity(0.75))
            .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // ⓪ 注入内核：先跑机型表自检，过了才执行
    private func step0() {
        QZRegistry.shared.selfcheckAll()
        let dt = QZRegistry.shared.featureVerdicts["device_table"]
        if dt?.isOK != true {
            tip = "⓪ 机型表自检没过，未执行：\(dt?.text ?? "未匹配")"
            return
        }
        if mgr.dsready {
            tip = "⓪ 内核已就绪，无需再注入"
            return
        }
        QZRegistry.shared.beginAttempt("kernel.inject")
        tip = "⓪ 注入内核中…"
        NSLog("[vkprobe] step0 注入内核")
        eng.start()
    }

    private func autoProbe() {
        DispatchQueue.global(qos: .userInitiated).async {
            let (ok, msg) = QZRegistry.shared.run(featureID: "remotecall")
            DispatchQueue.main.async {
                QZRegistry.shared.selfcheckAll()
                self.tip = ok ? "自检通过：\(msg)" : "① Duo 自检未过：\(msg)"
            }
        }
    }

    // ① Duo 远程调用自检（tx_duo_getpid）：先重置上回判定，再现场自检
    private func step1() {
        QZDuoProbe.shared.reset()
        QZRegistry.shared.selfcheckAll()
        tip = "① Duo getpid 自检中…"
        NSLog("[vkprobe] step1 duo getpid selfcheck")
        DispatchQueue.global(qos: .userInitiated).async {
            let (ok, msg) = QZRegistry.shared.run(featureID: "remotecall")
            DispatchQueue.main.async {
                QZRegistry.shared.selfcheckAll()
                self.tip = ok ? "① \(msg) pid=\(QZDuoProbe.shared.pid)" : "① \(msg)"
            }
        }
    }

    // ①b 非主线程（线程表第二个线程）Duo 自检：验证「不挂主线程」路径是否可行
    private func step1b() {
        tip = "①b 非主线程 Duo getpid 自检中…（Cyanide 实测此路止于 post-wake trigger）"
        NSLog("[vkprobe] step1b duo nonmain getpid selfcheck")
        DispatchQueue.global(qos: .userInitiated).async {
            let r = qz_duo_selfcheck_nonmain()
            DispatchQueue.main.async {
                if r > 0 {
                    self.tip = "①b 非主线程 Duo OK：pid=\(r)（不挂主线程路径可用）"
                } else {
                    self.tip = "①b 非主线程 Duo 失败 rc=\(r)（参考实现同样止于 post-wake；走 ① 主线程 + live pump）"
                }
            }
        }
    }

    // ② Duo 悬浮窗画框：填 3 个测试框（横屏点坐标，宽 SH 高 SW）
    private func step2() {
        QZRegistry.shared.selfcheckAll()
        let b = UIScreen.main.bounds
        let sw = Double(min(b.width, b.height))
        let sh = Double(max(b.width, b.height))
        qz_set_ov_count(Int32(3))
        qz_set_ov_rect(Int32(0), Float(sh * 0.25), Float(sw * 0.25), 60, 120)
        qz_set_ov_rect(Int32(1), Float(sh * 0.50), Float(sw * 0.40), 80, 150)
        qz_set_ov_rect(Int32(2), Float(sh * 0.70), Float(sw * 0.20), 50, 100)
        qz_set_ov_stop(0)
        tip = "② Duo 悬浮窗启动中（看日志 RC DUO OVERLAY）"
        NSLog("[vkprobe] step2 duo overlay")
        let (ok, msg) = QZRegistry.shared.run(featureID: "overlay")
        if !ok { tip = "② 未执行：\(msg)" }
    }

    private func step3() {
        qz_set_ov_stop(1)
        QZDuoProbe.shared.stopOverlay()
        QZRegistry.shared.endAttempt()
        tip = "③ 已请求停止绘制循环（下一帧生效）"
    }
}
