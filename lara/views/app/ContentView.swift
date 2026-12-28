//
//  ContentView.swift
//  lara
//
//  Created by ruter on 23.03.26.
//

import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject private var mgr: laramgr
    @ObservedObject private var logger = globallogger
    @AppStorage("selectedMethod") private var selectedmethod: method = .hybrid
    @AppStorage("logsdisplaymode") private var selectedlogsdisplaymode: logsdisplaymode = .toolbar
    @AppStorage("loggerNoBS") private var loggernobs: Bool = true
    
    @State private var showSettings: Bool = false
    @State private var dlingkcache: Bool = false
    @State private var fetchingProfile: Bool = false
    
    init() {
        globallogger.capture()
    }
    
    var body: some View {
        NavigationStack {
            List {
                AlertsSection
                KRWSection
                RCSection
                ActionsSection
                DebugSection
                InlineLogsSection
            }
            .kelnelGlassList()
            .navigationTitle("Kelnel文件管理器")
            .toolbar {
                if selectedlogsdisplaymode == .toolbar {
                    Button(action: {
                        mgr.showLogs.toggle()
                    }) {
                        Image(systemName: "terminal")
                    }
                }
                Button(action: {
                    showSettings.toggle()
                }) {
                    Image(systemName: "gear")
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
        }
        .onAppear {
            if !mgr.profileReady && !fetchingProfile {
                fetchSignedProfile()
            }
        }
    }

    private func fetchSignedProfile() {
        guard !fetchingProfile else { return }
        fetchingProfile = true
        RemoteProfileUpdater.shared.refreshProfile { ok, status in
            DispatchQueue.main.async {
                offsets_init()
                mgr.profileReady = lara_profile_ready()
                fetchingProfile = false
                print("[profileui] fetch result=\(ok ? 1 : 0) status=\(status) ready=\(mgr.profileReady ? 1 : 0)")
                fflush(stdout)
            }
        }
    }
    
    private var AlertsSection: some View {
        Section {
            if !mgr.hasOffsets {
                PlainAlert(title: "还没找到偏移数据", icon: "exclamationmark.triangle.fill", text: "缺少内核缓存的偏移数据。先点「开始注入」，再点「下载内核缓存」。")
            }
        }
    }
    
    private var KRWSection: some View {
        Section {
            LabeledContent(content: {
                if mgr.dsready {
                    Image(systemName: "checkmark.circle")
                } else if mgr.dsrunning {
                    VStack(alignment: .trailing, spacing: 2) {
                        HStack {
                            Text("\(Int(mgr.dsprogress * 100))%")
                            ProgressView()
                        }
                        if !mgr.dsstatus.isEmpty {
                            Text(mgr.dsstatus)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                } else if mgr.dsattempted && mgr.dsfailed {
                    Image(systemName: "xmark.circle")
                }
            }) {
                Button((mgr.dsattempted && mgr.dsfailed) ? "重试注入" : "开始注入", action: {
                    offsets_init()
                    mgr.profileReady = lara_profile_ready()
                    mgr.run()
                })
                .disabled(mgr.dsready || mgr.dsrunning || isdebugged() || !mgr.profileReady)
            }
            if mgr.dsrunning {
                Button("取消注入", role: .destructive) {
                    mgr.cancelRun()
                }
            }
            if !mgr.profileReady && !mgr.dsrunning && !mgr.dsready {
                VStack(alignment: .leading, spacing: 4) {
                    Text("这台设备或这个系统版本还没拿到签名配置")
                        .font(.footnote)
                        .foregroundColor(.red)
                    Text(String(format: "%@ / %@", String(cString: lara_profile_current_machine()), String(cString: lara_profile_current_build())))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .monospaced()
                    Text("当前注入支持 iOS 27.0–27.2.1，并且要有签名配置。先刷新配置缓存，或换到受支持的版本。")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Button(action: { fetchSignedProfile() }) {
                        if fetchingProfile {
                            HStack { Text("正在拉取签名配置…"); ProgressView() }
                        } else {
                            Text("拉取签名配置")
                        }
                    }
                    .disabled(fetchingProfile)
                }
            } else if !mgr.dsstatus.isEmpty && !mgr.dsready && !mgr.dsrunning {
                Text(mgr.dsstatus)
                    .font(.footnote)
                    .foregroundColor(mgr.dsfailed ? .red : .secondary)
            }
            
            if mgr.mteSafeMode && mgr.dsready {
                Text("检测到 MTE 硬件：只走 socket 通道，ANE DMA 已停用。")
                    .font(.caption2)
                    .foregroundColor(.orange)
            } else if mgr.mteDegradedMode && mgr.dsready {
                Text("MTE 硬件：socket 通道用不了，已改用 ANE 兜底（可能不稳）。")
                    .font(.caption2)
                    .foregroundColor(.orange)
            }
            if !mgr.hasOffsets {
                Button {
                    guard !dlingkcache else { return }
                    dlingkcache = true

                    DispatchQueue.global(qos: .userInitiated).async {
                        let fetched = fetchkcache()

                        if fetched {
                            let dlkc = dlkcache()
                            DispatchQueue.main.async {
                                mgr.hasOffsets = dlkc
                                dlingkcache = false
                            }
                            return
                        }

                        DispatchQueue.main.async {
                            mgr.hasOffsets = false
                            dlingkcache = false
                        }
                    }
                } label: {
                    if dlingkcache {
                        HStack {
                            Text("正在下载内核缓存…")
                            Spacer()
                            ProgressView()
                        }
                    } else {
                        Text("下载内核缓存")
                    }
                }
                .disabled(dlingkcache || !mgr.dsready)
            } else {
                if selectedmethod == .hybrid {
                    LabeledContent(content: {
                        if mgr.vfsready && mgr.sbxready {
                            Image(systemName: "checkmark.circle")
                        } else if mgr.vfsrunning || mgr.sbxrunning {
                            HStack {
                                Text("运行中…")
                                ProgressView()
                            }
                        } else if (mgr.vfsattempted && mgr.vfsfailed) || (mgr.sbxattempted && mgr.sbxfailed) {
                            Image(systemName: "xmark.circle")
                        }
                    }) {
                        Button("初始化系统", action: {
                            mgr.vfsinit { _ in
                                mgr.sbxescape()
                            }
                        })
                        .disabled(!mgr.hasOffsets || !mgr.dsready || mgr.vfsrunning || mgr.sbxrunning || (mgr.vfsready && mgr.sbxready))
                    }
                    // VFS-only path for A19 MTE devices / Font Overwrite:
                    // separate row so the two buttons never render as one
                    // combined "Initialize System Font Overwrite" label.
                    LabeledContent(content: {
                        if mgr.vfsready {
                            Image(systemName: "checkmark.circle")
                        } else if mgr.vfsrunning {
                            HStack {
                                Text("运行中…")
                                ProgressView()
                            }
                        } else if mgr.vfsattempted && mgr.vfsfailed {
                            Image(systemName: "xmark.circle")
                        }
                    }) {
                        VStack(alignment: .leading, spacing: 2) {
                            Button("字体替换") {
                                mgr.vfsinit()
                            }
                            .disabled(!mgr.hasOffsets || !mgr.dsready || mgr.vfsrunning || mgr.sbxrunning || mgr.vfsready)
                            Text("只做文件层（跳过沙盒越狱）")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                // initalize vfs
                if selectedmethod == .vfs {
                    LabeledContent(content: {
                        if mgr.vfsready {
                            Image(systemName: "checkmark.circle")
                        } else if mgr.vfsrunning {
                            HStack {
                                Text("\(Int(mgr.dsprogress * 100))%")
                                ProgressView()
                            }
                        } else if mgr.vfsattempted && mgr.vfsfailed {
                            Image(systemName: "xmark.circle")
                        }
                    }) {
                        Button("初始化文件层", action: {
                            mgr.vfsinit()
                        })
                        .disabled(!mgr.dsready || mgr.vfsready || mgr.vfsrunning || isdebugged())
                    }
                }
                
                // escape sandbox
                if selectedmethod == .sbx {
                    LabeledContent(content: {
                        if mgr.sbxready {
                            Image(systemName: "checkmark.circle")
                        } else if mgr.sbxrunning {
                            HStack {
                                Text("运行中…")
                                ProgressView()
                            }
                        } else if mgr.sbxattempted && mgr.sbxfailed {
                            Image(systemName: "xmark.circle")
                        }
                    }) {
                        Button("越出沙盒", action: {
                            mgr.sbxescape()
                        })
                        .disabled(!mgr.dsready || mgr.sbxready || mgr.sbxrunning || isdebugged())
                    }
                }
            }
        } header: {
            HeaderLabel(text: "内核读写", icon: "externaldrive")
        } footer: {
            if isdebugged() {
                Text("挂着调试器时用不了。")
            }
        }
    }
    
    private var RCSection: some View {
        Group {
            #if !DISABLE_REMOTECALL
            Section {
                // init remotecall
                LabeledContent(content: {
                    if mgr.rcready {
                        Image(systemName: "checkmark.circle")
                    } else if mgr.rcrunning {
                        HStack {
                            Text("运行中…")
                            ProgressView()
                        }
                    } else if mgr.rcfailed {
                        Image(systemName: "xmark.circle")
                    }
                }) {
                    Button("初始化远程调用", action: {
                        mgr.rcinit(process: "SpringBoard", migbypass: false) { success in
                            if success {
                                mgr.logmsg("rc init succeeded!")
                                let pid = mgr.rccall(name: "getpid")
                                mgr.logmsg("remote getpid() returned: \(pid)")
                            } else {
                                mgr.logmsg("rc init failed")
                                mgr.rcfailed = true
                            }
                        }
                    })
                    .disabled(!mgr.dsready || isdebugged() || mgr.rcrunning || mgr.rcready)
                }
                
                // destroy remotecall
                if mgr.rcready {
                    Button("销毁远程调用", action: {
                        mgr.rcdestroy()
                    })
                }
            } header: {
                HeaderLabel(text: "远程调用", icon: "syringe")
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    if let error = mgr.rcLastError ?? mgr.sbProc?.lastError {
                        Text(LF("Error: %@", String(describing: error)))
                            .foregroundColor(.red)
                    }
                    if RemoteCall.isLiveContainerRuntime() && !RemoteCall.isLiveProcessRuntime() {
                        Text("远程调用需要 LiveContainer 的 PAC 启动环境；没有它时主注入一般还能跑。")
                    }
                    if isdebugged() {
                        Text("挂着调试器时用不了。")
                    }
                    Text("远程调用不太稳，偶尔会没反应。")
                    if isIOS16() {
                        Text("iOS 16 提示：点完「初始化远程调用」后马上拉下控制中心，成功率和速度都会好很多。")
                            .fontWeight(.semibold)
                            .foregroundColor(.orange)
                        Text("等了两分钟还没成功，就重启桌面、重新打开 Kelnel 再来一次。")
                            .fontWeight(.semibold)
                            .foregroundColor(.red)
                    }
                }
                .font(.footnote)
            }
            #endif
        }
    }
    
    private var ActionsSection: some View {
        Section(header: HeaderLabel(text: "常用操作", icon: "wrench.and.screwdriver")) {
            Button("重启桌面", action: {
                mgr.respring()
            })
            
            Button("强制恐慌重启（Panic）", action: {
                mgr.panic()
            })
            
            if isdebugged() {
                Button("断开调试器", action: {
                    exit(0)
                })
            }
        }
    }
    
    private var DebugSection: some View {
        Group {
            if weonadebugbuild_pjbweouttahereexclamationmark {
                if mgr.dsready {
                    Section(header: HeaderLabel(text: "Debug Only", icon: "ant")) {
                        LabeledContent("kernel_base") {
                            Text(String(format: "0x%llx", mgr.kernbase))
                                .font(.system(.body, design: .monospaced))
                                .foregroundColor(.secondary)
                        }
                        LabeledContent("kernel_slide") {
                            Text(String(format: "0x%llx", mgr.kernslide))
                                .font(.system(.body, design: .monospaced))
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var InlineLogsSection: some View {
        if selectedlogsdisplaymode == .content {
            Section {
                ScrollView {
                    if loggernobs {
                        let combined = logger.logs.joined(separator: "\n")
                        Text(combined)
                            .font(.system(size: 13, design: .monospaced))
                            .lineSpacing(1)
                            .textSelection(.enabled)
                            .onTapGesture {
                                UIPasteboard.general.string = combined
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            }
                    } else {
                        ForEach(Array(logger.logs.enumerated()), id: \.offset) { _, log in
                            Text(log)
                                .font(.system(size: 13, design: .monospaced))
                                .lineSpacing(1)
                                .textSelection(.enabled)
                                .onTapGesture {
                                    UIPasteboard.general.string = log
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                }
                        }
                    }
                }
                .frame(height: 250)
                
                Button("全部复制") {
                    UIPasteboard.general.string = logger.logs.joined(separator: "\n\n")
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                }
                
                Button("清空") {
                    logger.clear()
                }
                .foregroundColor(.red)
            } header: {
                HeaderLabel(text: "运行日志", icon: "terminal")
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(laramgr())
}
