//
//  qingzhou.swift
//  轻舟视界 —— 和平精英内核绘制工具
//  作者：轻舟  QQ 3897925219
//
//  仅保留内核注入、远程调用、配置存储三类能力；
//  文件管理器 / 系统调整 / Cyanide 移植 / 脚本加载器等全部移除。
//

import SwiftUI
import UIKit
import UniformTypeIdentifiers

var gAutorunMode: Bool = false

@main
struct QingzhouApp: App {
    @StateObject private var mgr = laramgr.shared
    @Environment(\.scenePhase) private var scenePhase

    init() {
        // 文件选择器拷贝修复
        if let fixMethod = class_getInstanceMethod(
            UIDocumentPickerViewController.self,
            #selector(UIDocumentPickerViewController.fix_init(forOpeningContentTypes:asCopy:))
        ), let origMethod = class_getInstanceMethod(
            UIDocumentPickerViewController.self,
            #selector(UIDocumentPickerViewController.init(forOpeningContentTypes:asCopy:))
        ) {
            method_exchangeImplementations(origMethod, fixMethod)
        }

        globallogger.capture()

        let kaOn = UserDefaults.standard.object(forKey: "keepAlive") == nil ? true : UserDefaults.standard.bool(forKey: "keepAlive")
        if kaOn {
            toggleka()
        }
    }

    var body: some Scene {
        WindowGroup {
            VK1KernelHome()
                .environmentObject(mgr)
                .preferredColorScheme(.dark)
                .onAppear {
                    _ = RemoteProfileUpdater.shared.ensureProfileForStartup()
                    offsets_init()
                    mgr.profileReady = lara_profile_ready()
                    mgr.hasOffsets = emergencyfixfunctiontobereplacedlateronquestionmark()
                }
                .onChange(of: scenePhase) { phase in
                    switch phase {
                    case .active:
                        mgr.handleSceneBecameActive()
                    case .inactive, .background:
                        if !qzAutoMode { mgr.suspendForBackground {} }
                    @unknown default:
                        break
                    }
                }
        }
    }
}

// 文件选择器强制拷贝
extension UIDocumentPickerViewController {
    @objc func fix_init(forOpeningContentTypes contentTypes: [UTType], asCopy: Bool) -> UIDocumentPickerViewController {
        return fix_init(forOpeningContentTypes: contentTypes, asCopy: true)
    }
}

extension String: @retroactive Error {}
