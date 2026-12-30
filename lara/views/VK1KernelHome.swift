import SwiftUI
import Combine

/// Van-内核 v1.0.0 —— 主页面 = 刷入内核页
/// 只有「开启内核」并 4 项自检全绿之后，下面的功能入口才开放。
struct VK1KernelHome: View {
    @ObservedObject private var mgr = laramgr.shared
    @ObservedObject private var reg = QZRegistry.shared
    @State private var tip = "点「开启内核」开始（Terminus ANE → kread/kwrite）"
    @State private var injecting = false
    @State private var checks: [VKKernelCheck] = []
    @State private var allGreen = false
    @State private var showProbe = false
    @State private var deviceLine = ""
    @State private var tableLine = ""
    @State private var tableOK = false
    @State private var logTail = ""
    private let tick = Timer.publish(every: 1.2, on: .main, in: .common).autoconnect()

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 12) {
                header
                deviceCard
                mainButton
                checkList
                featureList
                logCard
            }
            .padding(16)
        }
        .background(Color(red: 0.055, green: 0.06, blue: 0.09).ignoresSafeArea())
        .preferredColorScheme(.dark)
        .onAppear { bootstrap() }
        .onChange(of: mgr.dsready) { ok in
            if ok { onKernelReady() }
        }
        .onChange(of: mgr.dsfailed) { bad in
            if bad {
                injecting = false
                QZRegistry.shared.endAttempt()
                tip = "内核开启失败：\(mgr.dsstatus)"
            }
        }
        .onReceive(tick) { _ in
            let all = globallogger.allLogText()
            logTail = all.count > 1200 ? String(all.suffix(1200)) : all
        }
        .fullScreenCover(isPresented: $showProbe) {
            VKProbeRoot().preferredColorScheme(.dark)
        }
    }

    // MARK: - 顶部

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Van-内核").font(.system(size: 26, weight: .heavy)).foregroundColor(.white)
            Text("v1.0.0").font(.system(size: 13, weight: .semibold)).foregroundColor(.gray)
            Spacer()
            Button("清除跳过记录") {
                QZRegistry.shared.clearSkips()
                QZRegistry.shared.selfcheckAll()
                tip = "已清除跳过记录，可重新尝试开启内核"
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
                Text(deviceLine).font(.system(size: 12, design: .monospaced)).foregroundColor(.gray)
            }
            HStack(alignment: .top, spacing: 6) {
                Text(tableOK ? "✅" : "❌").font(.system(size: 13))
                Text(tableLine).font(.system(size: 11)).foregroundColor(tableOK ? .green.opacity(0.85) : .red.opacity(0.9))
            }
            HStack(alignment: .top, spacing: 6) {
                Text(mgr.dsready ? "✅" : "❓").font(.system(size: 13))
                Text(mgr.dsready ? "内核已开启 base=0x\(String(ds_get_kernel_base(), radix: 16))" : "内核未开启")
                    .font(.system(size: 11)).foregroundColor(.gray)
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.05))
        .cornerRadius(12)
    }

    private var mainButton: some View {
        Button { startKernel() } label: {
            HStack(spacing: 8) {
                Image(systemName: allGreen ? "checkmark.shield.fill" : "bolt.fill")
                Text(injecting ? "开启内核中…" : (allGreen ? "内核已开启 ✓" : "开启内核"))
                    .font(.system(size: 19, weight: .heavy))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(allGreen ? Color.green.opacity(0.55) :
                          (tableOK ? Color.accentColor.opacity(injecting ? 0.4 : 0.85) : Color.gray.opacity(0.35)))
            )
        }
        .buttonStyle(.plain)
        .disabled(injecting || !tableOK)
        .overlay(alignment: .bottom) {
            Text(tip).font(.system(size: 11)).foregroundColor(.orange)
                .padding(.top, 30).offset(y: 22)
        }
        .padding(.bottom, 26)
    }

    private var checkList: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("内核自检（4 项全绿才算成功）").font(.system(size: 12, weight: .bold)).foregroundColor(.white)
            if checks.isEmpty {
                Text("开启内核后自动跑：kread 魔数 / kwrite 写回 / KASLR / socket 载体")
                    .font(.system(size: 11)).foregroundColor(.gray)
            } else {
                ForEach(checks) { c in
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

    private var featureList: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("功能").font(.system(size: 12, weight: .bold)).foregroundColor(.white)
            lockRow("绘制（SpringBoard Duo 悬浮窗）", "方框 / 名字 / 血条 / 距离 / 队标 / 预警射线", enabled: allGreen, openable: false) {}
            lockRow("ESP 读取（allproc → UWorld → Actors → W2S）", "全机型向量扫描", enabled: allGreen, openable: false) {}
            lockRow("调试探针（Duo getpid / 画框测试）", "探针页：① Duo 自检 ② Duo 悬浮窗画框", enabled: allGreen, openable: true) { showProbe = true }
            if !allGreen {
                Text("先「开启内核」并 4/4 全绿，其它功能入口才会开放。").font(.system(size: 10)).foregroundColor(.gray)
            }
            if !reg.history.isEmpty {
                Text("上次失败记录").font(.system(size: 11, weight: .bold)).foregroundColor(.white).padding(.top, 4)
                ForEach(Array(reg.history.suffix(3)), id: \.self) { h in
                    Text(h).font(.system(size: 9)).foregroundColor(.gray)
                }
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.05))
        .cornerRadius(12)
    }

    private var logCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("日志").font(.system(size: 11, weight: .bold)).foregroundColor(.gray)
            Text(logTail.isEmpty ? "—" : logTail)
                .font(.system(size: 8, design: .monospaced)).foregroundColor(.gray.opacity(0.9))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(10)
        .background(Color.black.opacity(0.3))
        .cornerRadius(10)
    }

    private func lockRow(_ title: String, _ sub: String, enabled: Bool, openable: Bool, action: @escaping () -> Void) -> some View {
        Button {
            if enabled && openable { action() }
        } label: {
            HStack(spacing: 8) {
                Text(enabled ? (openable ? "🔓" : "✅") : "🔒").font(.system(size: 14))
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(.system(size: 13, weight: .semibold))
                        .foregroundColor(enabled ? .white : .gray.opacity(0.6))
                    Text(enabled ? (openable ? sub : sub + " · 已解锁（下一期开放）") : ("未开放 · 先开启内核"))
                        .font(.system(size: 10)).foregroundColor(.gray.opacity(enabled ? 0.9 : 0.5))
                }
                Spacer()
                if enabled && openable {
                    Image(systemName: "chevron.right").font(.system(size: 11)).foregroundColor(.gray)
                }
            }
            .padding(10)
            .background(Color.white.opacity(enabled ? 0.06 : 0.03))
            .cornerRadius(10)
        }
        .buttonStyle(.plain)
        .disabled(!(enabled && openable))
    }

    // MARK: - 逻辑

    private func bootstrap() {
        QZRegistry.shared.recoverFromLastRun()
        QZRegistry.shared.registerBuiltins()
        QZRegistry.shared.selfcheckAll()
        deviceLine = "\(QZDeviceCatalog.machine) / \(QZDeviceCatalog.build)"
        if let e = QZDeviceCatalog.shared.matchCurrent() {
            tableOK = true
            tableLine = "机型表命中：\(e.file)（内置 \(QZDeviceCatalog.shared.files.count) 份）"
        } else {
            tableOK = false
            tableLine = QZDeviceCatalog.shared.matchError ?? "机型表未命中 → 不支持"
        }
        if mgr.dsready { onKernelReady() }
    }

    private func startKernel() {
        guard !injecting else { return }
        // 机型表 fail-closed：未命中不执行
        guard QZDeviceCatalog.shared.matchCurrent() != nil else {
            tip = "不支持此机型/系统，不会执行：\(QZDeviceCatalog.shared.matchError ?? "")"
            return
        }
        if mgr.dsready { runChecks(); return }
        if QZRegistry.shared.skipIds.contains("kernel.inject") {
            tip = "上次崩在 kernel.inject，已自动跳过；点「清除跳过记录」后可重试"
            return
        }
        QZRegistry.shared.selfcheckAll()
        let dt = QZRegistry.shared.featureVerdicts["device_table"]
        if dt?.isOK != true {
            tip = "机型表自检未过，不执行：\(dt?.text ?? "")"
            return
        }
        QZRegistry.shared.beginAttempt("kernel.inject")
        injecting = true
        tip = "正在开启内核…（Terminus ANE → kread/kwrite）"
        mgr.run { ok in
            if !ok {
                injecting = false
                QZRegistry.shared.endAttempt()
                tip = "内核开启失败：\(mgr.dsstatus)"
            }
        }
    }

    private func onKernelReady() {
        injecting = false
        QZRegistry.shared.endAttempt()
        runChecks()
    }

    private func runChecks() {
        var list: [VKKernelCheck] = []
        let kbase = ds_get_kernel_base()

        // 1) kread 魔数
        let magic = ds_kread64(kbase)
        let magicOK = (magic == 0x0100000cfeedfacf)
        list.append(VKKernelCheck(id: "kread", title: "kread 魔数", ok: magicOK,
            detail: String(format: "0x%llx → 0x%llx（期望 0x100000cfeedfacf）", kbase, magic)))

        // 2) kwrite 写回（scratch 单元写→读→还原）
        let cell = ds_scratch_proof_cell()
        var kwOK = false
        var kwDetail = "取不到 scratch 单元"
        if cell != 0 {
            let orig = ds_kread64(cell)
            let pat: UInt64 = 0x4141414141414141
            ds_kwrite64(cell, pat)
            let got = ds_kread64(cell)
            ds_kwrite64(cell, orig)
            let back = ds_kread64(cell)
            kwOK = (got == pat) && (back == orig)
            kwDetail = String(format: "0x%llx 写→读 0x%llx，还原 0x%llx", cell, got, back)
        }
        list.append(VKKernelCheck(id: "kwrite", title: "kwrite 写回", ok: kwOK, detail: kwDetail))

        // 3) KASLR
        let slide = ds_get_kernel_slide()
        let sb = ds_static_kernel_base()
        let fileset = sb &- 0x8000
        let kaslrOK = slide != 0 && (slide & 0x3fff) == 0 && sb != 0 && kbase == (fileset &+ slide)
        list.append(VKKernelCheck(id: "kaslr", title: "KASLR", ok: kaslrOK,
            detail: String(format: "slide=0x%llx static=0x%llx", slide, sb)))

        // 4) socket 载体
        let sock = ds_stable_carrier_active() != 0
        list.append(VKKernelCheck(id: "socket", title: "socket 载体", ok: sock,
            detail: sock ? "socket carrier 活跃（MTE-safe）" : "socket 载体未启用（ANE 直读）"))

        checks = list
        allGreen = list.allSatisfy { $0.ok }
        tip = allGreen ? "内核已就绪 · 4/4 全绿" : "内核自检未全绿：看 ❌ 项"
        QZRegistry.shared.selfcheckAll()
    }
}

struct VKKernelCheck: Identifiable {
    let id: String
    let title: String
    let ok: Bool
    let detail: String
}
