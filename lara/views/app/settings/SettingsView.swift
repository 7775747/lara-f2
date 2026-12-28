//
//  SettingsView.swift
//  lara
//
//  Created by ruter on 29.03.26.
//

import SwiftUI
import UIKit
import UniformTypeIdentifiers

enum method: String, CaseIterable {
    case vfs = "VFS"
    case sbx = "SBX"
    case hybrid = "Hybrid"
}

enum fmAppsDisplayMode: String, CaseIterable {
    case UUID = "UUID"
    case bundleID = "Bundle ID"
    case appName = "App Name"
}

enum logsdisplaymode: String, CaseIterable {
    case tabs = "In Tabs"
    case toolbar = "In Toolbar"
    case content = "Directly in ContentView"
}

struct SettingsView: View {
    @EnvironmentObject var mgr: laramgr
    
    @AppStorage("selectedMethod") private var selectedMethod: method = .hybrid
    @AppStorage("keepAlive") private var keepAlive: Bool = false
    @AppStorage("stashKRW") private var stashKRW: Bool = false
    @AppStorage("keepSpringBoardRemoteCallAliveIOS16") private var keepSpringBoardRemoteCallAliveIOS16: Bool = false
    
    @State private var dlingkcache: Bool = false
    @State private var showkcacheimport: Bool = false
    @State private var importingkcache: Bool = false
    @State private var showkcachetips: Bool = false
    @State private var stashingKRWNow: Bool = false
    @State private var refreshingProfile: Bool = false
    
    @AppStorage("logsdisplaymode") private var selectedlogdisplaymode: logsdisplaymode = .toolbar
    @AppStorage("loggerNoBS") private var loggerNoBS: Bool = true
    
    @AppStorage("showFMInTabs") private var showFMInTabs: Bool = true
    @AppStorage("selectedFMAppsDisplayMode") private var selectedFMAppsDisplayMode: fmAppsDisplayMode = .appName
    @AppStorage("fmRecursiveSearch") private var fmRecursiveSearch: Bool = false
    
    @AppStorage("rcDockUnlimited") private var rcDockUnlimited: Bool = false
    @AppStorage("appLanguage") private var appLanguage: String = AppLanguage.system.rawValue
    
    var body: some View {
        NavigationStack {
            List {
                Section(header: HeaderLabel(text: "关于", icon: "info.circle")) {
                    AppInfoCell()
                    NavigationLink("致谢", destination: CreditsView())
                }

                Section(header: HeaderLabel(text: "配置文件", icon: "arrow.triangle.2.circlepath")) {
                    Button {
                        guard !refreshingProfile else { return }
                        refreshingProfile = true
                        RemoteProfileUpdater.shared.refreshProfile { ok, status in
                            DispatchQueue.main.async {
                                refreshingProfile = false
                                Alertinator.shared.alert(
                                    title: ok ? "配置已刷新" : "配置刷新失败",
                                    body: "返回：\(status)",
                                    showCancel: false
                                ) {}
                            }
                        }
                    } label: {
                        HStack {
                            Text("刷新配置")
                            Spacer()
                            if refreshingProfile { ProgressView() }
                        }
                    }
                    .disabled(refreshingProfile)
                }
                
                Section(header: HeaderLabel(text: "注入", icon: "ant")) {
                    Picker("", selection: $selectedMethod) {
                        ForEach(method.allCases, id: \.self) { method in
                            Text(L(method.rawValue)).tag(method)
                        }
                    }
                    .pickerStyle(.segmented)
                    
                    NavigationLink("手动改偏移", destination: OffsetManagementView())
                }
                
                Section(header: HeaderLabel(text: "语言", icon: "globe"), footer: Text("重启 Kelnel 后生效。")) {
                    Picker("界面语言", selection: $appLanguage) {
                        ForEach([AppLanguage.simplifiedChinese, AppLanguage.traditionalChinese]) { lang in
                            Text(lang.displayName).tag(lang.rawValue)
                        }
                    }
                    .pickerStyle(.menu)
                    .onChange(of: appLanguage) { newValue in
                        AppLanguage.apply(newValue)
                        Alertinator.shared.alert(
                            title: "语言已切换",
                            body: "重启 Kelnel 后新语言生效。",
                            showCancel: false,
                            actionLabel: "好"
                        ) {}
                    }
                }
                
                // kernelcache
                Section {
                    if !mgr.hasOffsets {
                        // this does not need to be here any longer, but i'll keep it here anyways.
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
                               
                        LabeledContent(content: {
                            Button(action: {
                                showkcachetips.toggle()
                            }) {
                                Image(systemName: "info.circle")
                            }
                        }) {
                            Button("导入内核缓存", action: {
                                guard !importingkcache else { return }
                                showkcacheimport = true
                            })
                            .disabled(dlingkcache || importingkcache)
                        }
                    } else {
                        Button("删除内核缓存", action: {
                            Alertinator.shared.alert(title: "清空内核缓存？", body: "会删掉全部内核缓存数据并清掉已存偏移，之后要重新下载才能继续用。", actionLabel: "确认", action: {
                                clearKcacheData()
                            })
                        })
                        .foregroundColor(.red)
                    }
                } header: {
                    HeaderLabel(text: "内核缓存", icon: "cpu")
                } footer: {
                    if (!mgr.hasOffsets && (!mgr.dsready || (!mgr.vfsready && !mgr.sbxready))) {
                        Text("提示：先点过首页的「开始注入」，才能下载内核缓存。\n\n删掉重下内核缓存有时能解决怪问题，遇到卡住可以先试这一步。")
                    } else {
                        Text("删掉重下内核缓存有时能解决怪问题，遇到卡住可以先试这一步。")
                    }
                }
                
                // tips
                if showkcachetips {
                    Section {
                        VStack(alignment: .leading, spacing: 0) {
                            Text("怎么拿到内核缓存（macOS）")
                                .font(.footnote.weight(.semibold))
                                .foregroundColor(.primary)
                            
                            Text("1. 下载 IPSW 工具。")
                            Link("https://github.com/blacktop/ipsw/releases",
                                 destination: URL(string: "https://github.com/blacktop/ipsw/releases")!)
                            
                            Text("2. 解压下载的压缩包。")
                            Text("3. 打开终端。")
                            Text("4. 切到解压出来的目录：")
                            Text("cd /path/to/ipsw_3.1.671_something_something/")
                                .font(.system(.caption2, design: .monospaced))
                                .textSelection(.enabled)
                                .foregroundColor(.primary)
                            
                            Text("5. 抽出内核：")
                            Text("./ipsw extract --kernel [drag your ipsw here]")
                                .font(.system(.caption2, design: .monospaced))
                                .textSelection(.enabled)
                                .foregroundColor(.primary)
                            
                            Text("6. 找到抽出来的 kernelcache 文件。")
                            Text("7. 把 kernelcache 传到手机的「文件」里。")
                            Text("8. 点上面的「导入内核缓存」，选中那个文件（例如 kernelcache.release.iPhone14,3）。")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.vertical, 4)
                    }
                }
                
                Section(header: HeaderLabel(text: "应用", icon: "gearshape"), footer: Text("打开「后台保活」后，退到后台也会继续运行。")) {
                    Toggle("后台保活", isOn: $keepAlive)
                        .onChange(of: keepAlive) { _ in
                            if keepAlive {
                                if !kaenabled { toggleka() }
                            } else {
                                if kaenabled { toggleka() }
                            }
                        }
                    Toggle("日志不显示分隔线", isOn: $loggerNoBS)
                    Picker("日志显示位置", selection: $selectedlogdisplaymode) {
                        ForEach(logsdisplaymode.allCases, id: \.self) { mode in
                            Text(L(mode.rawValue)).tag(mode)
                        }
                    }
                    .pickerStyle(.menu)
                }
                
                Section(header: HeaderLabel(text: "文件管理", icon: "folder"), footer: Text("「应用目录显示方式」决定文件管理里应用目录按什么名字排。")) {
                    Picker("应用目录显示方式", selection: $selectedFMAppsDisplayMode) {
                        ForEach(fmAppsDisplayMode.allCases, id: \.self) { mode in
                            Text(L(mode.rawValue)).tag(mode)
                        }
                    }
                    .pickerStyle(.menu)
                    Toggle("文件管理里递归搜索", isOn: $fmRecursiveSearch)
                    Toggle("底部显示文件管理标签", isOn: $showFMInTabs)
                }
                
                #if !DISABLE_REMOTECALL
                Section(header: HeaderLabel(text: "远程调用", icon: "syringe")) {
                    Toggle("暂存内核读写句柄", isOn: $stashKRW)
                        .onChange(of: stashKRW) { enabled in
                            if enabled && isIOS16() {
                                Alertinator.shared.alert(
                                    title: "iOS 16 提示",
                                    body: "iOS 16 上暂存内核读写不太稳，失败就多试几次。",
                                )
                            }
                        }
                    if isIOS16() {
                        Toggle("后台保持桌面远程调用", isOn: $keepSpringBoardRemoteCallAliveIOS16)
                        Text("注意：远程调用开着的时候 Kelnel 退出，桌面可能会重启一次。")
                            .font(.footnote.weight(.semibold))
                            .foregroundColor(.red)

                        Button {
                            guard !stashingKRWNow else { return }
                            stashingKRWNow = true
                            mgr.stashKRWToLaunchd { success in
                                stashingKRWNow = false
                                if success {
                                    Alertinator.shared.alert(
                                        title: "句柄已暂存",
                                        body: "内核读写句柄已经存进 launchd。",
                                    )
                                } else {
                                    let error = mgr.rcLastError ?? "再手动点几次「立即暂存」试试。"
                                    Alertinator.shared.alert(
                                        title: "暂存失败",
                                        body: error
                                    )
                                }
                            }
                        } label: {
                            if stashingKRWNow {
                                HStack {
                                    Text("正在暂存到 launchd…")
                                    Spacer()
                                    ProgressView()
                                }
                            } else {
                                Text("立即暂存到 launchd")
                            }
                        }
                        .disabled(!mgr.dsready || mgr.rcrunning || stashingKRWNow)
                    }
                    Toggle("允许 Dock 放超过 10 个图标", isOn: $rcDockUnlimited)
                }
                #endif
            }
            .kelnelGlassList()
            .navigationTitle("设置")
            .fileImporter(isPresented: $showkcacheimport, allowedContentTypes: [.data], allowsMultipleSelection: false) { result in
                switch result {
                case .success(let urls):
                    guard let url = urls.first else { return }
                    importingkcache = true
                    DispatchQueue.global(qos: .userInitiated).async {
                        var ok = false
                        let shouldStopAccess = url.startAccessingSecurityScopedResource()
                        defer {
                            if shouldStopAccess {
                                url.stopAccessingSecurityScopedResource()
                            }
                        }
                        let fm = FileManager.default
                        if let docs = fm.urls(for: .documentDirectory, in: .userDomainMask).first {
                            let dest = docs.appendingPathComponent("kernelcache")
                            do {
                                if fm.fileExists(atPath: dest.path) {
                                    try fm.removeItem(at: dest)
                                }
                                try fm.copyItem(at: url, to: dest)
                                ok = dlkcache()
                            } catch {
                                print("failed to import kernelcache: \(error)")
                                ok = false
                            }
                        }
                        DispatchQueue.main.async {
                            mgr.hasOffsets = ok
                            importingkcache = false
                        }
                    }
                case .failure:
                    break
                }
            }
        }
    }
    
    private func clearKcacheData() {
        let fm = FileManager.default
        
        UserDefaults.standard.removeObject(forKey: "lara.kernelcache_path")
        UserDefaults.standard.removeObject(forKey: "lara.kernelcache_size")
        
        let docsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let kernelcacheDocPath = docsPath.appendingPathComponent("kernelcache")
        
        do {
            if fm.fileExists(atPath: kernelcacheDocPath.path) {
                try fm.removeItem(at: kernelcacheDocPath)
                mgr.logmsg("Deleted kernelcache from Documents")
            }
        } catch {
            mgr.logmsg("Failed to delete kernelcache: \(error.localizedDescription)")
        }
        
        let tempPath = NSTemporaryDirectory()
        let tempFiles = ["kernelcache.release.ipad", "kernelcache.release.iphone", "kernelcache.release.ipad3", "kernelcache.release.iphone14,3"]
        
        for file in tempFiles {
            let path = tempPath + file
            do {
                if fm.fileExists(atPath: path) {
                    try fm.removeItem(atPath: path)
                    mgr.logmsg("Deleted temp kernelcache: \(file)")
                }
            } catch {
                mgr.logmsg("Failed to delete \(file): \(error.localizedDescription)")
            }
        }
        
        mgr.logmsg("Kernelcache data cleared")
        mgr.hasOffsets = false
    }
}
