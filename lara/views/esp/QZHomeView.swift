//
//  QZHomeView.swift
//  轻舟视界 · 驱动页（内核启动 / 远程调用 / 探针）
//

import SwiftUI
import UIKit
import Darwin
import UserNotifications

final class QZNotifier: NSObject, UNUserNotificationCenterDelegate {
    static let shared = QZNotifier()
    private var didSetup = false
    func setup() {
        guard !didSetup else { return }
        didSetup = true
        let c = UNUserNotificationCenter.current()
        c.delegate = self
        c.requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }
    func send(_ body: String, title: String = "轻舟视界") {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let req = UNNotificationRequest(identifier: "qz-" + UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(req, withCompletionHandler: nil)
    }
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound, .list])
    }
}

private var qzTrackTimer: DispatchSourceTimer?
var qzAutoMode = false
var qzTrackTickCount = 0

struct QZHomeView: View {
    @EnvironmentObject private var mgr: laramgr
    @ObservedObject private var logger = globallogger
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("keepAlive") private var keepAlive: Bool = false

    @State private var refreshingProfile = false
    @State private var profileMsg = ""
    @State private var selftestMsg = ""
    @State private var oneMsg = ""
    @State private var trackOn = false
    @State private var trackMsg = ""
    @State private var camMsg = ""
    @State private var rotMsg = ""
    @State private var w2sMsg = ""
    @State private var cacheMsg = ""
    @State private var probeMsg = ""
    @State private var gamePid: Int32 = 0
    @State private var rcPid: UInt64 = 0
    @State private var confirmRC = false
    @State private var copiedNote = ""
    @State private var probeBusy = false
    @State private var gamePmap: UInt64 = 0
    @State private var imageMsg = ""
    @State private var gameRunning: Bool? = nil
    @State private var gameName: String = ""
    @State private var gameBase: UInt64 = 0
    @State private var tryMsg: String = ""
    @State private var worldMsg: String = ""
    @State private var objMsg: String = ""
    @State private var plMsg: String = ""
    @State private var fdMsg: String = ""
    @State private var acMsg: String = ""
    @State private var chMsg: String = ""
    @State private var cvMsg: String = ""
    @State private var sfMsg: String = ""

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
        .onChange(of: scenePhase) { phase in
            // 切到后台就把探针停掉，别让内核读悬在半路
            if phase == .active {
                qz_probe_cancel(0)
                checkGameRunning()
            } else if !qzAutoMode {
                qz_probe_cancel(1)
            }
        }
        .onAppear {
            QZNotifier.shared.setup()
            checkGameRunning()
            clearCacheQuiet()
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
            if gameRunning == false {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 11))
                        .foregroundColor(QZ.amber)
                    Text("未检测到《和平精英》，请先打开《和平精英》")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(QZ.amber)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(QZ.amber.opacity(0.12))
                )
            }

            Button {
                runOneTap()
            } label: {
                Text("一键检测（全自动）")
            }
            .buttonStyle(QZGhostButtonStyle(tint: QZ.neon))
            .disabled(!mgr.dsready || probeBusy)

            Button {
                runOneShot()
            } label: {
                Text("一键扫描（全套）")
            }
            .buttonStyle(QZGhostButtonStyle(tint: QZ.neon))
            .disabled(!mgr.dsready || probeBusy)

            Button {
                qz_actor_cache_clear()
                runOneShot()
            } label: {
                Text("重扫名单（全扫·费缓存）")
            }
            .buttonStyle(QZGhostButtonStyle(tint: QZ.amber))
            .disabled(!mgr.dsready || probeBusy)

            if !oneMsg.isEmpty {
                Text(oneMsg)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(oneMsg.hasPrefix("一键扫描完") ? QZ.neon : QZ.danger)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Toggle(isOn: $trackOn) {
                Text("一键后台（自动全抓·每 3 秒）")
                    .font(.system(size: 13))
                    .foregroundColor(QZ.text)
            }
            .onChange(of: trackOn) { on in
                qzAutoMode = on
                if on { startTrack() } else { stopTrack() }
            }

            if !trackMsg.isEmpty {
                Text(trackMsg)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(QZ.neon)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button {
                probeCamera()
            } label: {
                Text("相机（找 POV / FOV）")
            }
            .buttonStyle(QZGhostButtonStyle(tint: QZ.violet))
            .disabled(!mgr.dsready || probeBusy)

            if !camMsg.isEmpty {
                Text(camMsg)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(QZ.dim)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button {
                probeRotation()
            } label: {
                Text("找朝向（旋转扫描）")
            }
            .buttonStyle(QZGhostButtonStyle(tint: QZ.neon))
            .disabled(!mgr.dsready || probeBusy)

            if !rotMsg.isEmpty {
                Text(rotMsg)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(QZ.dim)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button {
                probeW2S()
            } label: {
                Text("WorldToScreen（算屏幕坐标）")
            }
            .buttonStyle(QZGhostButtonStyle(tint: QZ.amber))
            .disabled(!mgr.dsready || probeBusy)

            if !w2sMsg.isEmpty {
                Text(w2sMsg)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(QZ.dim)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button {
                clearCache()
            } label: {
                Text("清缓存（清临时模型文件）")
            }
            .buttonStyle(QZGhostButtonStyle(tint: QZ.danger))
            .disabled(probeBusy)

            if !cacheMsg.isEmpty {
                Text(cacheMsg)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(QZ.dim)
                    .fixedSize(horizontal: false, vertical: true)
            }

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

            if gamePmap != 0 {
                Button {
                    readGameImage()
                } label: {
                    Text("读游戏内存自检")
                }
                .buttonStyle(QZGhostButtonStyle(tint: QZ.cyan))
                .disabled(!mgr.dsready || probeBusy)

                if !imageMsg.isEmpty {
                    Text(imageMsg)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(imageMsg.contains("✓") ? QZ.neon : QZ.danger)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if gameBase != 0 {
                Button {
                    tryDSOffsets()
                } label: {
                    Text("试偏移（小糊涂+引擎追索）")
                }
                .buttonStyle(QZGhostButtonStyle(tint: QZ.amber))
                .disabled(!mgr.dsready || probeBusy)

                if !tryMsg.isEmpty {
                    Text(tryMsg)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(QZ.dim)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Text("要在《和平精英》对局里点：大厅里世界还没立起来，读不到（会报 rc=-6）。")
                    .font(.system(size: 10))
                    .foregroundColor(QZ.faint)
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    walkWorld()
                } label: {
                    Text("翻世界（GWorld）")
                }
                .buttonStyle(QZGhostButtonStyle(tint: QZ.violet))
                .disabled(!mgr.dsready || probeBusy)

                if !worldMsg.isEmpty {
                    Text(worldMsg)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(QZ.dim)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Button {
                    probeObjectTable()
                } label: {
                    Text("扫对象表（GObjects）")
                }
                .buttonStyle(QZGhostButtonStyle(tint: QZ.cyan))
                .disabled(!mgr.dsready || probeBusy)

                if !objMsg.isEmpty {
                    Text(objMsg)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(QZ.dim)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Button {
                    tryPlayers()
                } label: {
                    Text("一步到位（找玩家名单）")
                }
                .buttonStyle(QZGhostButtonStyle(tint: QZ.neon))
                .disabled(!mgr.dsready || probeBusy)

                if !plMsg.isEmpty {
                    Text(plMsg)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(QZ.dim)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Button {
                    probeFields()
                } label: {
                    Text("试字段（世界上的偏移）")
                }
                .buttonStyle(QZGhostButtonStyle(tint: QZ.amber))
                .disabled(!mgr.dsready || probeBusy)

                if !fdMsg.isEmpty {
                    Text(fdMsg)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(QZ.dim)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Button {
                    tryActors()
                } label: {
                    Text("扫 Actor 名单")
                }
                .buttonStyle(QZGhostButtonStyle(tint: QZ.violet))
                .disabled(!mgr.dsready || probeBusy)

                if !acMsg.isEmpty {
                    Text(acMsg)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(QZ.dim)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Button {
                    tryCharacters()
                } label: {
                    Text("翻人物（STExtraSimpleChara）")
                }
                .buttonStyle(QZGhostButtonStyle(tint: QZ.neon))
                .disabled(!mgr.dsready || probeBusy)

                if !chMsg.isEmpty {
                    Text(chMsg)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(QZ.dim)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Button {
                    probeCharValues()
                } label: {
                    Text("人物字段（找血量/队伍）")
                }
                .buttonStyle(QZGhostButtonStyle(tint: QZ.cyan))
                .disabled(!mgr.dsready || probeBusy)

                if !cvMsg.isEmpty {
                    Text(cvMsg)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(QZ.dim)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Button {
                    probeSelf()
                } label: {
                    Text("找自己+相机（PlayerController）")
                }
                .buttonStyle(QZGhostButtonStyle(tint: QZ.amber))
                .disabled(!mgr.dsready || probeBusy)

                if !sfMsg.isEmpty {
                    Text(sfMsg)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(QZ.dim)
                        .fixedSize(horizontal: false, vertical: true)
                }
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
                let text = logger.allLogText()
                UIPasteboard.general.string = text
                let linecount = text.split(separator: "\n", omittingEmptySubsequences: true).count
                let chars = text.count
                if chars > 2_000_000 {
                    copiedNote = "已复制全部 \(linecount) 行（\(chars / 1000) K 字）"
                } else {
                    copiedNote = "已复制全部 \(linecount) 行"
                }
            } label: {
                Text(copiedNote.isEmpty ? "复制全部日志" : copiedNote)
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
                QZNotifier.shared.send("读取完毕：" + selftestMsg)
            }
        }
    }

    private func findGameProcess() {
        guard mgr.dsready else { probeMsg = "先启动内核"; return }
        if probeBusy { return }
        probeBusy = true
        qz_probe_cancel(0)
        probeMsg = "查找中：先翻系统进程表，再进内核取指针…"
        DispatchQueue.global(qos: .userInitiated).async {
            var foundPid: Int32 = 0
            var msg = ""

            // 1) 系统进程表：瞬间出结果，零内核读
            let list = qzListProcesses()
            if let e = list.first(where: { $0.name.lowercased().hasPrefix("shadowtracker") }) {
                foundPid = e.pid
                gameName = e.name
                msg = "系统表命中：\(e.name) (PID \(e.pid))"
            }

            // 2) 兜底：内核 allproc 链表按 shadow 关键字扫（每进程只读 16 字节名）
            if foundPid == 0 {
                var buf = [CChar](repeating: 0, count: 64)
                var pid: Int32 = 0
                qz_krw_verbose(0)
                let hit = qz_find_game_proc(&pid, &buf, Int32(buf.count))
                qz_krw_verbose(1)
                if qz_probe_cancelled() != 0 {
                    msg = "已中止：切到后台了"
                } else if hit == 1 && pid > 0 {
                    foundPid = pid
                    gameName = String(cString: buf)
                    msg = "内核链表命中：\(gameName) (PID \(pid))"
                } else {
                    msg = "没找到和平精英：确认游戏正开着（进程名 ShadowTrackerExtra）"
                }
            }

            DispatchQueue.main.async {
                gamePid = foundPid
                probeMsg = msg
                probeBusy = false
                QZNotifier.shared.send("读取完毕：" + probeMsg)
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
                    gamePmap = pmap
                    probeMsg = String(format: "已挂接 %@ (PID %d) · pmap 0x%llx", gameName.isEmpty ? "ShadowTrackerExtra" : gameName, pid, pmap)
                } else {
                    probeMsg = "挂接失败 rc=\(rc)"
                }
                probeBusy = false
                QZNotifier.shared.send("读取完毕：" + probeMsg)
            }
        }
    }

    // MARK: - 自动检测《和平精英》在不在

    private func checkGameRunning() {
        DispatchQueue.global(qos: .utility).async {
            // 先看系统进程表（瞬间）
            let list = qzListProcesses()
            if let hit = list.first(where: { $0.name.lowercased().hasPrefix("shadowtracker") }) {
                DispatchQueue.main.async {
                    gameRunning = true
                    if gamePid == 0 { gamePid = hit.pid }
                }
                return
            }
            if list.isEmpty {
                // 系统表给不出东西（被沙盒挡了）→ 状态未知，别乱提示
                DispatchQueue.main.async { gameRunning = nil }
                return
            }
            // 系统表里没有 → 内核 allproc 再确认一次（要内核就绪）
            let ready = laramgr.shared.dsready
            if !ready {
                DispatchQueue.main.async { gameRunning = list.contains { $0.name.lowercased().hasPrefix("shadowtracker") } }
                return
            }
            var buf = [CChar](repeating: 0, count: 64)
            var pid: Int32 = 0
            qz_krw_verbose(0)
            let hit = qz_find_game_proc(&pid, &buf, Int32(buf.count))
            qz_krw_verbose(1)
            DispatchQueue.main.async {
                if hit == 1 && pid > 0 {
                    gameRunning = true
                    if gamePid == 0 { gamePid = pid }
                } else {
                    gameRunning = false
                }
            }
        }
    }

    private func tryDSOffsets() {
        guard mgr.dsready else { tryMsg = "先启动内核"; return }
        guard gamePid > 0, gamePmap != 0, gameBase != 0 else { tryMsg = "先读游戏内存自检"; return }
        if probeBusy { return }
        probeBusy = true
        tryMsg = "试偏移中…（对局里才有数据，大厅读不到）"
        let pid = gamePid
        let pmap = gamePmap
        let base = gameBase
        DispatchQueue.global(qos: .userInitiated).async {
            qz_krw_verbose(0)
            qz_krw_silent(1)
            let rc = Int(qz_try_ds_offsets(UInt32(pid), pmap, base))
            _ = qz_try_gy_candidates(UInt32(pid), pmap, base)
            qz_krw_silent(0)
            qz_krw_verbose(1)
            DispatchQueue.main.async {
                if rc == 0 {
                    tryMsg = "试完：详细数字看「运行日志」里的 [try] 行"
                } else if rc == -2 || rc == -3 {
                    tryMsg = "读不到（rc=\(rc)）：多半在大厅。进对局再点一次。"
                } else {
                    tryMsg = "试偏移失败 rc=\(rc)"
                }
                probeBusy = false
                QZNotifier.shared.send("读取完毕：" + tryMsg)
            }
        }
    }

    private func walkWorld() {
        guard mgr.dsready else { worldMsg = "先启动内核"; return }
        guard gamePmap != 0, gameBase != 0 else { worldMsg = "先读游戏内存自检"; return }
        if probeBusy { return }
        probeBusy = true
        worldMsg = "正在翻 GWorld（要在对局里）…"
        let pid = gamePid
        let pmap = gamePmap
        let base = gameBase
        DispatchQueue.global(qos: .userInitiated).async {
            qz_krw_verbose(0)
            qz_krw_silent(1)
            let rc = Int(qz_walk_world(UInt32(pid), pmap, base))
            qz_krw_silent(0)
            qz_krw_verbose(1)
            DispatchQueue.main.async {
                worldMsg = rc == 0 ? "翻完：看「运行日志」的 [w] 和 [dw] W… 行" : "翻世界失败 rc=\(rc)"
                probeBusy = false
                QZNotifier.shared.send("读取完毕：" + worldMsg)
            }
        }
    }

    private func probeObjectTable() {
        guard mgr.dsready else { objMsg = "先启动内核"; return }
        guard gamePmap != 0, gameBase != 0 else { objMsg = "先读游戏内存自检"; return }
        if probeBusy { return }
        probeBusy = true
        objMsg = "正在扫对象总表（要在对局里）…"
        let pid = gamePid
        let pmap = gamePmap
        let base = gameBase
        DispatchQueue.global(qos: .userInitiated).async {
            qz_krw_verbose(0)
            qz_krw_silent(1)
            let rc = Int(qz_probe_object_table(UInt32(pid), pmap, base))
            qz_krw_silent(0)
            qz_krw_verbose(1)
            DispatchQueue.main.async {
                objMsg = rc == 0 ? "扫完：看「运行日志」的 [obj] 行" : "扫对象表失败 rc=\(rc)"
                probeBusy = false
                QZNotifier.shared.send("读取完毕：" + objMsg)
            }
        }
    }

    private func tryPlayers() {
        guard mgr.dsready else { plMsg = "先启动内核"; return }
        guard gamePmap != 0, gameBase != 0 else { plMsg = "先读游戏内存自检"; return }
        if probeBusy { return }
        probeBusy = true
        plMsg = "一步到位：世界 → 关卡 → 名单，要在对局里…"
        let pid = gamePid
        let pmap = gamePmap
        let base = gameBase
        DispatchQueue.global(qos: .userInitiated).async {
            qz_krw_verbose(0)
            qz_krw_silent(1)
            let rc = Int(qz_try_players(UInt32(pid), pmap, base))
            qz_krw_silent(0)
            qz_krw_verbose(1)
            DispatchQueue.main.async {
                plMsg = rc == 0 ? "跑完：看「运行日志」的 [pl] / [nm] / [dw] LV… 行" : "一步到位失败 rc=\(rc)"
                probeBusy = false
                QZNotifier.shared.send("读取完毕：" + plMsg)
            }
        }
    }

    private func probeFields() {
        guard mgr.dsready else { fdMsg = "先启动内核"; return }
        guard gamePmap != 0, gameBase != 0 else { fdMsg = "先读游戏内存自检"; return }
        if probeBusy { return }
        probeBusy = true
        fdMsg = "正在把候选字段往世界上套（要在对局里）…"
        let pid = gamePid
        let pmap = gamePmap
        let base = gameBase
        DispatchQueue.global(qos: .userInitiated).async {
            qz_krw_verbose(0)
            qz_krw_silent(1)
            let rc = Int(qz_probe_fields(UInt32(pid), pmap, base))
            qz_krw_silent(0)
            qz_krw_verbose(1)
            DispatchQueue.main.async {
                fdMsg = rc == 0 ? "套完：看「运行日志」的 [fd] 行" : "试字段失败 rc=\(rc)"
                probeBusy = false
                QZNotifier.shared.send("读取完毕：" + fdMsg)
            }
        }
    }

    private func tryActors() {
        guard mgr.dsready else { acMsg = "先启动内核"; return }
        guard gamePmap != 0, gameBase != 0 else { acMsg = "先读游戏内存自检"; return }
        if probeBusy { return }
        probeBusy = true
        acMsg = "正在扫 Actor 名单（126 条）…"
        let pid = gamePid
        let pmap = gamePmap
        let base = gameBase
        DispatchQueue.global(qos: .userInitiated).async {
            qz_krw_verbose(0)
            qz_krw_silent(1)
            let rc = Int(qz_try_actors(UInt32(pid), pmap, base))
            qz_krw_silent(0)
            qz_krw_verbose(1)
            DispatchQueue.main.async {
                acMsg = rc == 0 ? "扫完：看「运行日志」的 [ac] 行（找 Player 字样）" : "扫名单失败 rc=\(rc)"
                probeBusy = false
                QZNotifier.shared.send("读取完毕：" + acMsg)
            }
        }
    }

    private func tryCharacters() {
        guard mgr.dsready else { chMsg = "先启动内核"; return }
        guard gamePmap != 0, gameBase != 0 else { chMsg = "先读游戏内存自检"; return }
        if probeBusy { return }
        probeBusy = true
        chMsg = "正在挑人物（STExtraSimpleChara）…"
        let pid = gamePid
        let pmap = gamePmap
        let base = gameBase
        DispatchQueue.global(qos: .userInitiated).async {
            qz_krw_verbose(0)
            qz_krw_silent(1)
            let rc = Int(qz_try_characters(UInt32(pid), pmap, base))
            qz_krw_silent(0)
            qz_krw_verbose(1)
            DispatchQueue.main.async {
                chMsg = rc == 0 ? "挑完：看「运行日志」的 [ch] 行" : "翻人物失败 rc=\(rc)"
                probeBusy = false
                QZNotifier.shared.send("读取完毕：" + chMsg)
            }
        }
    }

    private func probeCharValues() {
        guard mgr.dsready else { cvMsg = "先启动内核"; return }
        guard gamePmap != 0, gameBase != 0 else { cvMsg = "先读游戏内存自检"; return }
        if probeBusy { return }
        probeBusy = true
        cvMsg = "正在念人物字段（int/float）…"
        let pid = gamePid
        let pmap = gamePmap
        let base = gameBase
        DispatchQueue.global(qos: .userInitiated).async {
            qz_krw_verbose(0)
            qz_krw_silent(1)
            let rc = Int(qz_probe_char_values(UInt32(pid), pmap, base))
            qz_krw_silent(0)
            qz_krw_verbose(1)
            DispatchQueue.main.async {
                cvMsg = rc == 0 ? "念完：看「运行日志」的 [cv] / [nm] / [dw] CH2 行" : "念人物字段失败 rc=\(rc)"
                probeBusy = false
                QZNotifier.shared.send("读取完毕：" + cvMsg)
            }
        }
    }

    private func probeSelf() {
        guard mgr.dsready else { sfMsg = "先启动内核"; return }
        guard gamePmap != 0, gameBase != 0 else { sfMsg = "先读游戏内存自检"; return }
        if probeBusy { return }
        probeBusy = true
        sfMsg = "正在找自己+相机（PlayerController）…"
        let pid = gamePid
        let pmap = gamePmap
        let base = gameBase
        DispatchQueue.global(qos: .userInitiated).async {
            qz_krw_verbose(0)
            qz_krw_silent(1)
            let rc = Int(qz_probe_self(UInt32(pid), pmap, base))
            qz_krw_silent(0)
            qz_krw_verbose(1)
            DispatchQueue.main.async {
                sfMsg = rc == 0 ? "跑完：看「运行日志」的 [sf] / [dw] PC / [dw] CAM 行" : "找自己失败 rc=\(rc)"
                probeBusy = false
                QZNotifier.shared.send("读取完毕：" + sfMsg)
            }
        }
    }

    private func runOneTap() {
        guard mgr.dsready else { oneMsg = "先启动内核"; return }
        if probeBusy { return }
        probeBusy = true
        qz_probe_cancel(0)
        oneMsg = "一键检测：找进程 → 挂接 → 读基址 → 全量扫描…"
        DispatchQueue.global(qos: .userInitiated).async {
            var pid: Int32 = 0
            var nm = ""
            let list = qzListProcesses()
            if let e = list.first(where: { $0.name.lowercased().hasPrefix("shadowtracker") }) {
                pid = e.pid
                nm = e.name
            }
            if pid == 0 {
                var buf = [CChar](repeating: 0, count: 64)
                var p: Int32 = 0
                qz_krw_verbose(0)
                let hit = qz_find_game_proc(&p, &buf, Int32(buf.count))
                qz_krw_verbose(1)
                if hit == 1 && p > 0 { pid = p; nm = String(cString: buf) }
            }
            if pid == 0 {
                DispatchQueue.main.async {
                    oneMsg = "一键检测失败：没找到和平精英进程"
                    probeBusy = false
                    QZNotifier.shared.send("一键检测失败：没找到和平精英进程")
                }
                return
            }
            var pmap: UInt64 = 0
            qz_krw_verbose(0)
            let rc1 = Int(krw_pid_pmap(UInt32(pid), &pmap))
            qz_krw_verbose(1)
            if rc1 != 0 || pmap == 0 {
                DispatchQueue.main.async {
                    oneMsg = "一键检测失败：挂接 rc=\(rc1)"
                    probeBusy = false
                    QZNotifier.shared.send("一键检测失败：挂接 rc=\(rc1)")
                }
                return
            }
            var base: UInt64 = 0
            var size: UInt64 = 0
            qz_krw_verbose(0)
            let rc2 = Int(qz_find_main_image(UInt32(pid), pmap, &base, &size))
            qz_krw_verbose(1)
            if rc2 != 1 || base == 0 {
                DispatchQueue.main.async {
                    oneMsg = "一键检测失败：读主程序基址 rc=\(rc2)"
                    probeBusy = false
                    QZNotifier.shared.send("一键检测失败：读基址 rc=\(rc2)")
                }
                return
            }
            qz_krw_verbose(0)
            qz_krw_silent(1)
            let rc3 = Int(qz_one_shot(UInt32(pid), pmap, base))
            qz_krw_silent(0)
            qz_krw_verbose(1)
            DispatchQueue.main.async {
                gamePid = pid
                if !nm.isEmpty { gameName = nm }
                gamePmap = pmap
                gameBase = base
                oneMsg = rc3 == 0 ? "一键检测完成（已开始持续扫描）" : "一键检测失败 rc=\(rc3)"
                probeBusy = false
                QZNotifier.shared.send(rc3 == 0 ? "一键检测完成：已开始持续扫描" : "一键检测失败 rc=\(rc3)")
                // v5.7：不再自动开 8 秒循环（它会在后台一直读 → ANE 缓存一直涨）
                if rc3 == 0 {
                    trackMsg = "一键检测完成（循环没开，要刷再手动开）"
                }
            }
        }
    }

    private func runOneShot() {
        guard mgr.dsready else { oneMsg = "先启动内核"; return }
        guard gamePmap != 0, gameBase != 0 else { oneMsg = "先读游戏内存自检"; return }
        if probeBusy { return }
        probeBusy = true
        oneMsg = "一键扫描中（要在对局里）…"
        let pid = gamePid
        let pmap = gamePmap
        let base = gameBase
        DispatchQueue.global(qos: .userInitiated).async {
            qz_krw_verbose(0)
            qz_krw_silent(1)
            let rc = Int(qz_one_shot(UInt32(pid), pmap, base))
            qz_krw_silent(0)
            qz_krw_verbose(1)
            DispatchQueue.main.async {
                oneMsg = rc == 0 ? "一键扫描完：详情看「运行日志」的 [one] 行" : "一键扫描失败 rc=\(rc)"
                probeBusy = false
                QZNotifier.shared.send(rc == 0 ? "读取完毕：一键扫描完成（看 [one] 行）" : "读取完毕：一键扫描失败 rc=\(rc)")
            }
        }
    }

    private func startTrack() {
        guard mgr.dsready else { trackMsg = "先启动内核"; trackOn = false; return }
        guard gamePmap != 0, gameBase != 0 else { trackMsg = "先挂接+读内存自检"; trackOn = false; return }
        stopTrack()
        let pid = gamePid
        let pmap = gamePmap
        let base = gameBase
        let t = DispatchSource.makeTimerSource(queue: DispatchQueue(label: "qz.track", qos: .userInitiated))
        t.schedule(deadline: .now(), repeating: 8.0)
        qzTrackTickCount = 0
        t.setEventHandler {
            qzTrackTickCount += 1
            if qzTrackTickCount > 30 {
                DispatchQueue.main.async {
                    trackOn = false
                    stopTrack()
                    trackMsg = "循环到 30 次自动停了（省缓存）"
                }
                return
            }
            qz_krw_verbose(0)
            qz_krw_silent(1)
            _ = qz_auto_tick(UInt32(pid), pmap, base)
            qz_krw_silent(0)
            qz_krw_verbose(1)
            let line = String(cString: qz_auto_line())
            DispatchQueue.main.async { trackMsg = line }
        }
        t.resume()
        qzTrackTimer = t
        trackMsg = "一键后台跑着了…"
    }

    private func stopTrack() {
        qzTrackTimer?.cancel()
        qzTrackTimer = nil
        trackMsg = "已停止"
    }

    private func probeCamera() {
        guard mgr.dsready else { camMsg = "先启动内核"; return }
        guard gamePmap != 0, gameBase != 0 else { camMsg = "先读游戏内存自检"; return }
        if probeBusy { return }
        probeBusy = true
        camMsg = "正在找相机 POV（要 2-3 秒）…"
        let pid = gamePid
        let pmap = gamePmap
        let base = gameBase
        DispatchQueue.global(qos: .userInitiated).async {
            qz_krw_verbose(0)
            qz_krw_silent(1)
            let rc = Int(qz_probe_camera(UInt32(pid), pmap, base))
            qz_krw_silent(0)
            qz_krw_verbose(1)
            DispatchQueue.main.async {
                camMsg = rc == 0 ? "相机扫完：看「运行日志」的 [cam] 行" : "相机扫描失败 rc=\(rc)"
                probeBusy = false
                QZNotifier.shared.send(camMsg)
            }
        }
    }

    private func probeRotation() {
        guard mgr.dsready else { rotMsg = "先启动内核"; return }
        guard gamePmap != 0, gameBase != 0 else { rotMsg = "先读游戏内存自检"; return }
        if probeBusy { return }
        probeBusy = true
        rotMsg = "正在找朝向（旋转/四元数扫描）…"
        let pid = gamePid
        let pmap = gamePmap
        let base = gameBase
        DispatchQueue.global(qos: .userInitiated).async {
            qz_krw_verbose(0)
            qz_krw_silent(1)
            let rc = Int(qz_probe_rotation(UInt32(pid), pmap, base))
            qz_krw_silent(0)
            qz_krw_verbose(1)
            DispatchQueue.main.async {
                rotMsg = rc == 0 ? "扫完：看「运行日志」的 [rot] 行" : "找朝向失败 rc=\(rc)"
                probeBusy = false
                QZNotifier.shared.send(rotMsg)
            }
        }
    }

    private func probeW2S() {
        guard mgr.dsready else { w2sMsg = "先启动内核"; return }
        guard gamePmap != 0, gameBase != 0 else { w2sMsg = "先读游戏内存自检"; return }
        if probeBusy { return }
        probeBusy = true
        w2sMsg = "正在算屏幕坐标（WorldToScreen）…"
        let sb = UIScreen.main.bounds
        let sscale = UIScreen.main.scale
        qz_set_screen(Double(max(sb.width, sb.height) * sscale), Double(min(sb.width, sb.height) * sscale))
        let pid = gamePid
        let pmap = gamePmap
        let base = gameBase
        DispatchQueue.global(qos: .userInitiated).async {
            qz_krw_verbose(0)
            qz_krw_silent(1)
            let rc = Int(qz_probe_w2s(UInt32(pid), pmap, base))
            qz_krw_silent(0)
            qz_krw_verbose(1)
            DispatchQueue.main.async {
                w2sMsg = rc == 0 ? "算完：看「运行日志」的 [w2s] 行" : "WorldToScreen 失败 rc=\(rc)"
                probeBusy = false
                QZNotifier.shared.send(w2sMsg)
            }
        }
    }

    private func clearCacheQuiet() {
        let fm = FileManager.default
        let docs = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
        var n = 0
        var freed: Int64 = 0
        for t in ["krw_tmp", "krw_leak"] {
            let d = docs.appendingPathComponent(t)
            if let en = fm.enumerator(at: d, includingPropertiesForKeys: [.fileSizeKey]) {
                for case let u as URL in en {
                    if let sz = (try? u.resourceValues(forKeys: [.fileSizeKey]).fileSize) { freed += Int64(sz) }
                    if (try? fm.removeItem(at: u)) != nil { n += 1 }
                }
            }
        }
        if let items = try? fm.contentsOfDirectory(at: docs, includingPropertiesForKeys: [.fileSizeKey]) {
            for u in items where u.lastPathComponent.hasPrefix("krw_") || u.lastPathComponent.hasPrefix("debug_leak_") {
                if let sz = (try? u.resourceValues(forKeys: [.fileSizeKey]).fileSize) { freed += Int64(sz) }
                if (try? fm.removeItem(at: u)) != nil { n += 1 }
            }
        }
        if n > 0 {
            cacheMsg = String(format: "启动清理：%d 个临时文件，%.1f MB", n, Double(freed) / 1048576.0)
        }
    }

    private func clearCache() {
        let fm = FileManager.default
        let docs = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
        var freed: Int64 = 0
        var n = 0
        for t in ["krw_tmp", "krw_leak"] {
            let d = docs.appendingPathComponent(t)
            if let en = fm.enumerator(at: d, includingPropertiesForKeys: [.fileSizeKey]) {
                for case let u as URL in en {
                    if let sz = (try? u.resourceValues(forKeys: [.fileSizeKey]).fileSize) { freed += Int64(sz) }
                    if (try? fm.removeItem(at: u)) != nil { n += 1 }
                }
            }
        }
        if let items = try? fm.contentsOfDirectory(at: docs, includingPropertiesForKeys: [.fileSizeKey]) {
            for u in items where u.lastPathComponent.hasPrefix("krw_") || u.lastPathComponent.hasPrefix("debug_leak_") {
                if let sz = (try? u.resourceValues(forKeys: [.fileSizeKey]).fileSize) { freed += Int64(sz) }
                if (try? fm.removeItem(at: u)) != nil { n += 1 }
            }
        }
        cacheMsg = String(format: "已清理 %d 个临时文件，释放 %.1f MB", n, Double(freed) / 1048576.0)
        QZNotifier.shared.send(cacheMsg)
    }

    private func readGameImage() {
        guard mgr.dsready else { imageMsg = "先启动内核"; return }
        guard gamePid > 0, gamePmap != 0 else { imageMsg = "先查找进程并挂接"; return }
        if probeBusy { return }
        probeBusy = true
        imageMsg = "正在读游戏主程序头（扫它的内存分区表）…"
        let pid = gamePid
        let pmap = gamePmap
        DispatchQueue.global(qos: .userInitiated).async {
            var base: UInt64 = 0
            var size: UInt64 = 0
            qz_krw_verbose(0)
            let rc = Int(qz_find_main_image(UInt32(pid), pmap, &base, &size))
            var segNote = ""
            if rc == 1 && base != 0 {
                // 第二关 1/2：读 Mach-O 装载命令，拿各段范围
                let nseg = Int(qz_dump_segments(UInt32(pid), pmap, base))
                var parts: [String] = []
                if nseg > 0 {
                    for i in 0..<Int(qz_seg_count()) {
                        let nm = String(cString: qz_seg_name(Int32(i)))
                        if nm == "__DATA" || nm == "__DATA_CONST" {
                            parts.append(String(format: "%@ 0x%llx (%.1f MB)", nm, qz_seg_va(Int32(i)), Double(qz_seg_size(Int32(i))) / 1048576.0))
                        }
                    }
                }
                if !parts.isEmpty { segNote = " · " + parts.joined(separator: " · ") }
            }
            qz_krw_verbose(1)
            DispatchQueue.main.async {
                if rc == 1 && base != 0 {
                    gameBase = base
                    imageMsg = String(format: "主程序基址 0x%llx · %.1f MB · 头 0xfeedfacf ✓", base, Double(size) / 1048576.0) + segNote
                } else {
                    imageMsg = "没读到主程序头 rc=\(rc)"
                }
                probeBusy = false
            }
        }
    }
}
