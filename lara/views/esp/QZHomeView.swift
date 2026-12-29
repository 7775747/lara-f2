//
//  QZHomeView.swift
//  轻舟视界 · 驱动页（内核启动 / 远程调用 / 探针）
//

import SwiftUI
import UIKit
import Darwin

struct QZHomeView: View {
    @EnvironmentObject private var mgr: laramgr
    @ObservedObject private var logger = globallogger
    @AppStorage("keepAlive") private var keepAlive: Bool = false

    @State private var refreshingProfile = false
    @State private var profileMsg = ""
    @State private var selftestMsg = ""
    @State private var probeMsg = ""
    @State private var gamePid: Int32 = 0
    @State private var rcPid: UInt64 = 0
    @State private var confirmRC = false
    @State private var copiedNote = ""
    @State private var probeBusy = false

    // MARK: - 状态映射

    private var progress: Double {
        if mgr.dsready { return 1 }
        if mgr.dsrunning { return max(0.02, min(1, mgr.dsprogress)) }
        if mgr.dsfailed { return 1 }
        return 0
    }

    private var stateText: String {
        if mgr.dsready { return "内核已就绪" }
        if mgr.dsrunning { return "内核注入中" }
        if mgr.dsfailed { return "注入失败" }
        if !mgr.profileReady { return "等待签名配置" }
        return "等待启动"
    }

    private var stateColor: Color {
        if mgr.dsready { return QZ.neon }
        if mgr.dsrunning { return QZ.cyan }
        if mgr.dsfailed { return QZ.danger }
        return QZ.dim
    }

    // MARK: - 页面

    var body: some View {
        ZStack {
            QZBackground()
            ScrollView {
                VStack(spacing: 14) {
                    header
                    statusPanel
                    stepsPanel
                    statsPanel
                    devicePanel
                    probePanel
                    QZPanel {
                        QZToggleRow(
                            "后台保活",
                            note: "切到和平精英时把本界挂在后台继续读取，关掉后随系统回收。",
                            isOn: $keepAlive
                        )
                        .onChange(of: keepAlive) { on in
                            if on {
                                if !kaenabled { toggleka() }
                            } else {
                                if kaenabled { toggleka() }
                            }
                        }
                    }
                    logPanel
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 30)
            }
        }
        .onChange(of: mgr.rcready) { ready in
            if ready { rcPid = mgr.rccall(name: "getpid") }
        }
    }

    // MARK: - 顶部标题

    private var header: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(QZ.neon.opacity(0.14)).frame(width: 46, height: 46)
                Circle().strokeBorder(QZ.neon.opacity(0.65), lineWidth: 1.2).frame(width: 46, height: 46)
                Text("轻")
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundColor(QZ.neon)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("轻舟视界")
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                Text("和平精英 · 内核绘制")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(QZ.dim)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 3) {
                Text("v2.0")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(QZ.cyan)
                Text("iOS \(UIDevice.current.systemVersion)")
                    .font(.system(size: 10))
                    .foregroundColor(QZ.faint)
            }
        }
        .padding(.top, 4)
    }

    // MARK: - 状态卡

    private var statusPanel: some View {
        QZPanel {
            HStack(spacing: 16) {
                ZStack {
                    Circle().stroke(Color.white.opacity(0.08), lineWidth: 8)
                    Circle()
                        .trim(from: 0, to: CGFloat(progress))
                        .stroke(
                            AngularGradient(colors: [QZ.neon, QZ.cyan, QZ.violet, QZ.neon], center: .center),
                            style: StrokeStyle(lineWidth: 8, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 2) {
                        Text("\(Int(progress * 100))%")
                            .font(.system(size: 17, weight: .heavy, design: .monospaced))
                            .foregroundColor(.white)
                        Text(mgr.dsready ? "就绪" : (mgr.dsrunning ? "注入" : (mgr.dsfailed ? "失败" : "待机")))
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundColor(QZ.dim)
                    }
                }
                .frame(width: 86, height: 86)

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 7) {
                        QZDot(color: stateColor)
                        Text(stateText)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(QZ.text)
                    }
                    if !mgr.dsstatus.isEmpty {
                        Text(mgr.dsstatus)
                            .font(.system(size: 11))
                            .foregroundColor(QZ.dim)
                            .lineLimit(2)
                    } else {
                        Text("点下面按钮，一步注入内核并挂上远程调用。")
                            .font(.system(size: 11))
                            .foregroundColor(QZ.dim)
                    }
                    if mgr.mteSafeMode {
                        QZTag(text: "MTE 安全模式", color: QZ.amber)
                    } else if mgr.mteDegradedMode {
                        QZTag(text: "ANE 兜底模式", color: QZ.amber)
                    }
                }
                Spacer(minLength: 0)
            }

            if mgr.dsready {
                HStack(spacing: 10) {
                    QZTag(text: "内核读写已通", color: QZ.neon)
                    if mgr.rcready { QZTag(text: "远程调用已通", color: QZ.cyan) }
                }
            }

            actionButtons
        }
    }

    @ViewBuilder
    private var actionButtons: some View {
        if mgr.dsrunning {
            Button {
                mgr.cancelRun()
            } label: {
                Text("取消注入")
            }
            .buttonStyle(QZGhostButtonStyle(tint: QZ.danger))
        } else if mgr.dsready {
            if mgr.rcready {
                Text("内核与远程调用都已就绪，去「绘制」页配参数。")
                    .font(.system(size: 12))
                    .foregroundColor(QZ.dim)
            } else if mgr.rcrunning {
                Text("正在初始化远程调用…")
                    .font(.system(size: 12))
                    .foregroundColor(QZ.cyan)
            } else {
                Text("远程调用会在桌面进程里造线程、改内核结构；出错会直接重启手机（内核 panic）。")
                    .font(.system(size: 11))
                    .foregroundColor(QZ.danger)
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    confirmRC = true
                } label: {
                    Text("初始化远程调用（高风险）")
                }
                .buttonStyle(QZPrimaryButtonStyle(tint: rcOffsetsOK ? QZ.cyan : QZ.danger))
                .disabled(!rcOffsetsOK)
                .confirmationDialog(
                    "这一步出错会直接重启手机，且无法提前预知。确认继续？",
                    isPresented: $confirmRC,
                    titleVisibility: .visible
                ) {
                    Button("我确认，继续初始化", role: .destructive) {
                        mgr.rcinit(process: "SpringBoard")
                    }
                    Button("先不点", role: .cancel) {}
                }

                if !rcOffsetsOK {
                    Text("当前签名配置不含远程调用偏移，已禁用该按钮。")
                        .font(.system(size: 11))
                        .foregroundColor(QZ.danger)
                }
                if let err = mgr.rcLastError, !err.isEmpty {
                    Text("上一次失败：\(err)")
                        .font(.system(size: 11))
                        .foregroundColor(QZ.danger)
                }
            }
        } else {
            Button {
                mgr.run()
            } label: {
                Text("启动内核")
            }
            .buttonStyle(QZPrimaryButtonStyle(tint: QZ.neon))
            .disabled(mgr.dsrunning)

            if !mgr.profileReady {
                Button {
                    refreshProfile()
                } label: {
                    Text(refreshingProfile ? "正在刷新签名配置…" : "刷新签名配置")
                }
                .buttonStyle(QZGhostButtonStyle(tint: QZ.cyan))
                .disabled(refreshingProfile)

                let machine = String(cString: lara_profile_current_machine())
                let build = String(cString: lara_profile_current_build())
                Text("当前设备 \(machine) / \(build)")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(QZ.faint)
            }

            if !profileMsg.isEmpty {
                Text(profileMsg)
                    .font(.system(size: 11))
                    .foregroundColor(QZ.dim)
            }
        }
    }

    // MARK: - 三步状态

    private var stepsPanel: some View {
        QZPanel("启动流程", icon: "list.number") {
            stepRow(index: 1, title: "内核注入", note: "ANE 通道进内核，拿到读写能力",
                    state: mgr.dsready ? .ok : (mgr.dsrunning ? .running : (mgr.dsfailed ? .fail : .idle)))
            Divider().overlay(Color.white.opacity(0.07))
            stepRow(index: 2, title: "远程调用", note: "在桌面进程拿一块执行环境，绘制窗口用它挂",
                    state: mgr.rcready ? .ok : (mgr.rcrunning ? .running : (mgr.rcfailed ? .fail : .idle)))
            Divider().overlay(Color.white.opacity(0.07))
            stepRow(index: 3, title: "后台保活", note: "让本界在游戏前台时继续活着",
                    state: keepAlive ? .ok : .idle)
        }
    }

    private enum StepState { case idle, running, ok, fail }

    private func stepRow(index: Int, title: String, note: String, state: StepState) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(Color.white.opacity(0.05)).frame(width: 30, height: 30)
                switch state {
                case .ok:
                    Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)).foregroundColor(QZ.neon)
                case .running:
                    ProgressView().scaleEffect(0.6)
                case .fail:
                    Image(systemName: "xmark").font(.system(size: 12, weight: .bold)).foregroundColor(QZ.danger)
                case .idle:
                    Text("\(index)").font(.system(size: 12, weight: .bold, design: .monospaced)).foregroundColor(QZ.faint)
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 14, weight: .semibold)).foregroundColor(QZ.text)
                Text(note).font(.system(size: 10)).foregroundColor(QZ.dim).lineLimit(1)
            }
            Spacer()
            switch state {
            case .ok: QZTag(text: "完成", color: QZ.neon)
            case .running: QZTag(text: "进行中", color: QZ.cyan)
            case .fail: QZTag(text: "失败", color: QZ.danger)
            case .idle: QZTag(text: "待机", color: QZ.faint)
            }
        }
    }

    // MARK: - 数据格

    private var statsPanel: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            QZStatTile(label: "内核基址", value: mgr.dsready ? String(format: "0x%llx", mgr.kernbase) : "—", tint: QZ.neon)
            QZStatTile(label: "内核滑动", value: mgr.dsready ? String(format: "0x%llx", mgr.kernslide) : "—", tint: QZ.cyan)
            QZStatTile(label: "读写次数", value: mgr.dsready ? "\(Int(ds_krw_load_count()))" : "—", tint: QZ.violet)
            QZStatTile(label: "桌面 PID", value: mgr.rcready && rcPid != 0 ? "\(rcPid)" : "—", tint: QZ.amber)
        }
    }

    // MARK: - 探针

    private var probePanel: some View {
        QZPanel("内核探针", icon: "waveform.path.ecg") {
            Button {
                runSelfTest()
            } label: {
                Text("跨进程读自检")
            }
            .buttonStyle(QZGhostButtonStyle(tint: QZ.cyan))
            .disabled(!mgr.dsready)

            if !selftestMsg.isEmpty {
                Text(selftestMsg)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(selftestMsg.hasPrefix("OK") ? QZ.neon : QZ.danger)
            }

            Button {
                findGameProcess()
            } label: {
                Text("查找和平精英进程")
            }
            .buttonStyle(QZGhostButtonStyle(tint: QZ.violet))
            .disabled(!mgr.dsready)

            if gamePid > 0 {
                Button {
                    attachGame()
                } label: {
                    Text("挂接 PID \(gamePid)")
                }
                .buttonStyle(QZGhostButtonStyle(tint: QZ.neon))
                .disabled(!mgr.dsready)
            }

            if !probeMsg.isEmpty {
                Text(probeMsg)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(QZ.dim)
            }

            if probeBusy {
                HStack(spacing: 6) {
                    ProgressView().scaleEffect(0.6)
                    Text("后台跑探针，界面可以继续点")
                        .font(.system(size: 10))
                        .foregroundColor(QZ.faint)
                }
            }

            Button {
                dumpAllProcs()
            } label: {
                Text("列出全部进程名（诊断）")
            }
            .buttonStyle(QZGhostButtonStyle(tint: QZ.amber))
            .disabled(!mgr.dsready || probeBusy)

            Text("探针只用第一步的内核读写：不碰远程调用（SpringBoard），也不用沙盒逃逸。")
                .font(.system(size: 10))
                .foregroundColor(QZ.faint)
        }
    }

    // MARK: - 日志

    private var logPanel: some View {
        QZPanel("运行日志", icon: "terminal") {
            let tail = logger.logs.suffix(40)
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(Array(tail.enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(QZ.dim)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .frame(height: 150)

            Button {
                UIPasteboard.general.string = logger.logs.suffix(400).joined(separator: "\n")
                copiedNote = "已复制 \(min(logger.logs.count, 400)) 行日志"
            } label: {
                Text(copiedNote.isEmpty ? "复制日志" : copiedNote)
            }
            .buttonStyle(QZGhostButtonStyle(tint: QZ.cyan))
        }
    }

    // MARK: - 设备与系统

    private var rcOffsetsOK: Bool { qz_rc_profile_valid() != 0 }

    private var devicePanel: some View {
        QZPanel("设备与系统", icon: "iphone") {
            infoRow("机型", qzSysctlString("hw.machine"))
            Divider().overlay(Color.white.opacity(0.06))
            infoRow("系统", "iOS \(UIDevice.current.systemVersion) · " + qzSysctlString("kern.osversion"))
            Divider().overlay(Color.white.opacity(0.06))
            infoRow("签名配置", mgr.profileReady ? "已就绪" : "缺失（这台机型/版本没有签名数据）")
            Divider().overlay(Color.white.opacity(0.06))
            infoRow("内核 VA 位宽", qz_profile_vabits() > 0 ? "\(qz_profile_vabits()) bit" : "—")
            Divider().overlay(Color.white.opacity(0.06))
            infoRow("远程调用偏移", rcOffsetsOK ? "有" : "无")
            Divider().overlay(Color.white.opacity(0.06))
            infoRow("ANE HWX 子类型", qz_profile_subtype() > 0 ? "\(qz_profile_subtype())" : "—")
        }
    }

    private func infoRow(_ key: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(key)
                .font(.system(size: 12))
                .foregroundColor(QZ.dim)
            Spacer(minLength: 10)
            Text(value)
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundColor(QZ.text)
                .multilineTextAlignment(.trailing)
        }
    }

    // MARK: - 动作

    private func refreshProfile() {
        guard !refreshingProfile else { return }
        refreshingProfile = true
        profileMsg = ""
        RemoteProfileUpdater.shared.refreshProfile { ok, status in
            DispatchQueue.main.async {
                refreshingProfile = false
                offsets_init()
                mgr.profileReady = lara_profile_ready()
                profileMsg = ok ? "签名配置已更新" : "刷新失败：\(status)"
            }
        }
    }

    // 探针统一放后台队列跑：内核读在这台机上一次 2.2 ms，主线程跑会卡界面
    private func runSelfTest() {
        guard mgr.dsready else { selftestMsg = "先启动内核"; return }
        if probeBusy { return }
        probeBusy = true
        selftestMsg = "自检中…"
        DispatchQueue.global(qos: .userInitiated).async {
            let p = UnsafeMutablePointer<UInt64>.allocate(capacity: 1)
            p.pointee = 0x515A455350540001
            var got: UInt64 = 0
            qz_krw_verbose(0)   // 关掉逐次 kread 的日志，避免把 stdout 管道灌满
            let rc = Int(krw_pid_read(UInt32(getpid()), UInt64(UInt(bitPattern: p)), &got, MemoryLayout<UInt64>.size))
            qz_krw_verbose(1)
            p.deallocate()
            let magic: UInt64 = 0x515A455350540001
            DispatchQueue.main.async {
                if rc == 0 && got == magic {
                    selftestMsg = String(format: "OK · 读回 0x%llx", got)
                } else {
                    selftestMsg = String(format: "失败 rc=%d got=0x%llx", rc, got)
                }
                probeBusy = false
            }
        }
    }

    private func findGameProcess() {
        guard mgr.dsready else { probeMsg = "先启动内核"; return }
        if probeBusy { return }
        probeBusy = true
        probeMsg = "查找中…（allproc 链表逐个翻，几秒）"
        DispatchQueue.global(qos: .userInitiated).async {
            var buf = [CChar](repeating: 0, count: 64)
            var foundPid: Int32 = 0
            var msg = ""

            qz_krw_verbose(0)
            for key in ["pubg", "tmgp", "peace", "gamefor"] {
                var pid: Int32 = 0
                let hit = qz_find_proc_like(key, &pid, &buf, Int32(buf.count))
                if hit == 1 && pid > 0 {
                    foundPid = pid
                    msg = "内核链表命中：\(String(cString: buf)) (PID \(pid))"
                    break
                }
            }
            if foundPid == 0 {
                // 兜底：sysctl 进程表（沙盒里可能被系统过滤）
                let list = qzListProcesses()
                let keys = ["pubg", "tmgp", "peace", "gamefor", "ue4", "nrc"]
                let hits = list.filter { entry in
                    let n = entry.name.lowercased()
                    return keys.contains { n.contains($0) }
                }
                if let first = hits.first {
                    foundPid = first.pid
                    msg = "sysctl 命中 \(hits.count) 个 · 选中 \(first.name) (PID \(first.pid))"
                } else {
                    msg = "allproc 与 sysctl 都没匹配到（sysctl \(list.count) 条）"
                }
            }
            qz_krw_verbose(1)

            DispatchQueue.main.async {
                gamePid = foundPid
                probeMsg = msg
                probeBusy = false
            }
        }
    }

    private func attachGame() {
        guard mgr.dsready else { probeMsg = "先启动内核"; return }
        guard gamePid > 0 else { probeMsg = "先查找进程"; return }
        if probeBusy { return }
        probeBusy = true
        probeMsg = "挂接中…"
        let pid = gamePid
        DispatchQueue.global(qos: .userInitiated).async {
            var pmap: UInt64 = 0
            qz_krw_verbose(0)
            let rc = Int(krw_pid_pmap(UInt32(pid), &pmap))
            qz_krw_verbose(1)
            DispatchQueue.main.async {
                if rc == 0 && pmap != 0 {
                    probeMsg = String(format: "已挂接 PID %d · pmap 0x%llx", pid, pmap)
                } else {
                    probeMsg = "挂接失败 rc=\(rc)"
                }
                probeBusy = false
            }
        }
    }

    private func dumpAllProcs() {
        guard mgr.dsready else { return }
        if probeBusy { return }
        probeBusy = true
        probeMsg = "正在列进程名…"
        DispatchQueue.global(qos: .userInitiated).async {
            qz_krw_verbose(0)
            let n = Int(qz_dump_procs())
            qz_krw_verbose(1)
            DispatchQueue.main.async {
                probeMsg = "已列 \(n) 个进程名，见下方「运行日志」里的 [procs] 行"
                probeBusy = false
            }
        }
    }
}
