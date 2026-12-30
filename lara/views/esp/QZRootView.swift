//
//  QZRootView.swift
//  轻舟视界 · 底部四个页面
//

import SwiftUI
import UIKit
import Combine
import Darwin
import QuartzCore

struct QZRootView: View {
    @EnvironmentObject private var mgr: laramgr
    @State private var tab: Int = 0

    var body: some View {
#if CHEAT_MODE
        QZLoaderView()
#else
        TabView(selection: $tab) {
            QZHomeView()
                .tabItem {
                    Label("驱动", systemImage: "bolt.fill")
                }
                .tag(0)

            QZEspView()
                .tabItem {
                    Label("绘制", systemImage: "viewfinder")
                }
                .tag(1)

            QZAimView()
                .tabItem {
                    Label("自瞄", systemImage: "scope")
                }
                .tag(2)

            QZSettingsView()
                .tabItem {
                    Label("设置", systemImage: "slider.horizontal.3")
                }
                .tag(3)
        }
        .tint(QZ.neon)
#endif
    }
}

#if CHEAT_MODE

// MARK: - 盒子

struct QZBox: Identifiable {
    let id: UInt64
    let rect: CGRect
    let name: String
    let hp: Double
    let hpMax: Double
    let dist: Double
    let enemy: Bool
    let isSelf: Bool
    let team: Int32
}

// MARK: - 支持机型/系统索引（来自 lara-f2 /v1/index.json，2026-12-28 快照）
// 87 款机型（iPhone 35 + iPad 52）、1557 个 机型×系统 组合、29 个系统构建。
enum QZSupportIndex {
    static let json = """
{"machines":{"iPad12,1":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a","24C101","24C69"],"iPad12,2":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a","24C101","24C69"],"iPad13,1":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,10":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,11":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,16":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,17":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,18":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,19":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,2":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,4":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,5":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,6":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,7":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,8":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad13,9":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad14,1":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad14,10":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad14,11":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad14,2":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad14,3":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad14,4":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad14,5":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad14,6":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad14,8":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad14,9":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad15,3":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad15,4":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad15,5":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad15,6":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad15,7":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad15,8":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad16,1":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad16,10":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad16,11":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad16,2":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad16,3":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad16,4":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad16,5":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad16,6":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad16,8":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad16,9":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad17,1":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad17,2":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad17,3":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad17,4":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad19,1":["24B8120","24B8156"],"iPad19,2":["24B8120","24B8156"],"iPad8,10":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad8,11":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad8,12":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPad8,9":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5380l","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone12,1":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone12,3":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone12,5":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone12,8":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone13,1":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone13,2":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone13,3":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone13,4":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone14,2":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone14,3":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone14,4":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone14,5":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone14,6":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone14,7":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone14,8":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone15,2":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone15,3":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone15,4":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone15,5":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone16,1":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone16,2":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone17,1":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone17,2":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone17,3":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone17,4":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone17,5":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a","24C69"],"iPhone18,1":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone18,2":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone18,3":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone18,4":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone18,5":["24A435","24A437","24A446","24A5355q","24A5370h","24A5380h","24A5390f","24A5408d","24A5418b","24A5424a","24A5430a","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone19,2":["24A427","24A435","24A437","24A446","24A8428","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone19,3":["24A427","24A435","24A437","24A446","24A8428","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"],"iPhone19,4":["24A94232","24A94425","24B91020","24B91034"],"iPhone19,7":["24A427","24A435","24A437","24A446","24A8428","24B115","24B119","24B156","24B5084k","24B5089g","24B5099f","24B5110a"]},"versions":{"24A435":"27.0","24A437":"27.0","24A446":"27.0.1","24A5355q":"27.0","24A5370h":"27.0","24A5380h":"27.0","24A5380l":"27.0","24A5390f":"27.0","24A5408d":"27.0","24A5418b":"27.0","24A5424a":"27.0","24A5430a":"27.0","24B115":"27.2","24B119":"27.2","24B156":"27.2.1","24B5084k":"27.2","24B5089g":"27.2","24B5099f":"27.2","24B5110a":"27.2","24C101":"27.3.1","24C69":"27.3","24B8120":"27.2","24B8156":"27.2.1","24A427":"27.0","24A8428":"27.0","24A94232":"27.1","24A94425":"27.1","24B91020":"27.2","24B91034":"27.2.1"}}
"""

    private static let parsed: (machines: [String: [String]], versions: [String: String]) = {
        guard let obj = try? JSONSerialization.jsonObject(with: Data(json.utf8)),
              let d = obj as? [String: Any] else { return ([:], [:]) }
        var machines: [String: [String]] = [:]
        if let m = d["machines"] as? [String: [String]] { machines = m }
        var versions: [String: String] = [:]
        if let v = d["versions"] as? [String: String] { versions = v }
        return (machines, versions)
    }()

    static var machineCount: Int { parsed.machines.count }
    static var comboCount: Int { parsed.machines.values.reduce(0) { $0 + $1.count } }

    static func localMachine() -> String { String(cString: lara_profile_current_machine()) }
    static func localBuild() -> String { String(cString: lara_profile_current_build()) }

    static func isLocalSupported() -> Bool {
        let m = localMachine(), b = localBuild()
        return (parsed.machines[m] ?? []).contains(b)
    }

    static func localSummary() -> String {
        let m = localMachine(), b = localBuild()
        let builds = parsed.machines[m] ?? []
        if builds.isEmpty { return "\(m) · 机型未收录" }
        if builds.contains(b) {
            let v = parsed.versions[b] ?? "?"
            return "\(m) · iOS \(v) (\(b)) ✓ 支持"
        }
        return "\(m) · \(b) 这个版本没收录"
    }
}

// MARK: - 引擎（待命 → 自动接游戏 → 定时扫描 → 解析 → 发盒子）

final class QZCheatEngine: ObservableObject {
    enum Phase { case idle, injecting, armed, running }

    @Published var phase: Phase = .idle
    @Published var status = "点「一键开启」"
    @Published var detail = "先注入内核；没开游戏也会先待命"
    @Published var hits: [QZBox] = []
    @Published var screenW: Double = 2622
    @Published var screenH: Double = 1206
    @Published var gamePid: Int32 = 0
    @Published var carrier = "—"
    @Published var hitCount = 0
    @Published var lastNote = ""
    @Published var inMatch = false

    struct OneInfo {
        var name = ""
        var hp: Double = 0
        var hpMax: Double = 0
        var team: Int32 = -1
        var dist: Double = 0
        var isSelf = false
        var state: Int32 = 0
    }

    private let queue = DispatchQueue(label: "qz.cheat", qos: .userInitiated)
    private var timer: DispatchSourceTimer?
    private var pid: Int32 = 0
    private var pmap: UInt64 = 0
    private var base: UInt64 = 0
    private var busy = false
    private var lastScan: TimeInterval = 0
    private var kernelReady = false
    private var failCount = 0
    private var screenScale = 3.0
    private var ovHandle: UInt64 = 0
    private var ovReady = false
    private var lastOverlayTry: TimeInterval = 0
    private var lastOvPush: TimeInterval = 0
    private var lastRects: [Float] = []
    private var boxBuf = [qz_box_t](repeating: qz_box_t(), count: 32)
    private var lastUI: TimeInterval = 0
    private var lastMatchLog: TimeInterval = 0
    // 同一次游戏进程只走一次 vm_map 找主程序段（vm_map 条目在加载/切换时会变，反复走容易踩到释放的条目）
    private var baseCachePid: Int32 = 0
    private var baseCache: UInt64 = 0
    private var baseCacheSize: UInt64 = 0

    // MARK: 控制（主线程调用）

    func start() {
        guard phase == .idle else { return }
        let ud = UserDefaults.standard
        let autoWait = ud.object(forKey: "qcAutoWait") == nil ? true : ud.bool(forKey: "qcAutoWait")
        if !autoWait && !QZCheatEngine.gameRunning() {
            status = "没看到和平精英"
            detail = "设置里「没开游戏先待命」关着；先把游戏开起来再点"
            return
        }
        if !QZSupportIndex.isLocalSupported() {
            detail = "本机组合不在支持表里：\(QZSupportIndex.localSummary())"
        }
        status = "启动中…"
        if laramgr.shared.dsready {
            kernelReady = true
            arm()
        } else {
            phase = .injecting
            status = "注入内核中…"
            detail = "ANE 通道进内核，完了自动待命"
            laramgr.shared.run()
        }
    }

    func onKernelReady() {
        kernelReady = true
        if phase == .injecting { arm() }
    }

    func stop() {
        timer?.cancel()
        timer = nil
        if ovReady, let proc = laramgr.shared.sbProc {
            qz_ov_destroy(proc, ovHandle)
        }
        ovReady = false
        ovHandle = 0
        phase = .idle
        status = "已停止"
        detail = "再点「一键开启」重新待命"
        hits = []
        hitCount = 0
        qzAutoMode = false
    }

    /// 从 Documents 里导入 profile（签名 JSON 信封）：验签通过就写缓存并当场生效
    func importLocalProfile() -> String {
        let fm = FileManager.default
        let docs = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let files = (try? fm.contentsOfDirectory(at: docs, includingPropertiesForKeys: nil)) ?? []
        let m = QZSupportIndex.localMachine()
        let b = QZSupportIndex.localBuild()
        var tried = 0
        var lastErr = ""
        for f in files.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
            let ext = f.pathExtension.lowercased()
            guard ext == "json" || ext == "txt" else { continue }
            guard let data = try? Data(contentsOf: f), data.count > 100 else { continue }
            tried += 1
            var errBuf = [CChar](repeating: 0, count: 256)
            let ok: Bool = data.withUnsafeBytes { raw -> Bool in
                guard let base = raw.bindMemory(to: UInt8.self).baseAddress else { return false }
                return m.withCString { mc in
                    b.withCString { bc in
                        lara_profile_verify_signed_bytes(base, data.count, mc, bc, true, &errBuf, 256)
                    }
                }
            }
            if ok {
                let cachePath = String(cString: lara_profile_cached_path(m, b))
                try? data.write(to: URL(fileURLWithPath: cachePath))
                return "导入成功：\(f.lastPathComponent)（已生效）"
            }
            lastErr = String(cString: errBuf)
        }
        if tried == 0 { return "Documents 里没找到 json 文件" }
        return "试了 \(tried) 个文件，都通不过：\(lastErr)"
    }

    /// 还原内核 socket 队列（防 App 被杀时 sbflush panic）；断开后要重开 App 才能再扫
    func safeDisconnect() {
        timer?.cancel()
        timer = nil
        if ovReady, let proc = laramgr.shared.sbProc {
            qz_ov_destroy(proc, ovHandle)
        }
        ovReady = false
        ovHandle = 0
        phase = .idle
        status = "已断开"
        detail = "正在还原 socket 队列…"
        hits = []
        hitCount = 0
        qzAutoMode = false
        queue.async { [weak self] in
            ds_suspend_carrier()
            DispatchQueue.main.async {
                self?.detail = "socket 队列已还原，现在退出 App 安全"
            }
        }
    }

    // MARK: 待命

    private func arm() {
        phase = .armed
        status = "已注入 · 待命中"
        detail = "现在去开和平精英，进游戏自动出框"
        let ud = UserDefaults.standard
        let keep = ud.object(forKey: "qcKeepAlive") == nil ? true : ud.bool(forKey: "qcKeepAlive")
        // 待命/运行期间一直跳过后台挂起（穿透切到游戏、RemoteCall 要一直活着）
        qzAutoMode = true
        if keep && !kaenabled { toggleka() }
        carrier = laramgr.shared.mteSafeMode ? "socket 载体" : (laramgr.shared.mteDegradedMode ? "ANE 直读" : "—")
        lastNote = ""
        startTimer()
        if carrier == "ANE 直读" { tryCarrierRetry(times: 3) }
        queue.async { [weak self] in
            let ud2 = UserDefaults.standard
            let hide = ud2.object(forKey: "qcHideProc") == nil ? true : ud2.bool(forKey: "qcHideProc")
            guard hide else { return }
            let n = Int(qz_hide_rename("mDNSResponder"))
            DispatchQueue.main.async {
                if n > 0 { self?.detail = "进程名已隐身（改 \(n) 处）" }
            }
        }
    }

    /// 内核起来后 socket 载体没成功的话，隔一会儿自动再试几次；成功了以后读写改走 socket，不再建 ANE 模型。
    func tryCarrierRetry(times: Int) {
        if carrier == "socket 载体" { return }
        queue.async { [weak self] in
            for _ in 0..<max(1, times) {
                usleep(1_500_000)
                let rc = Int(ds_resume_carrier())
                if rc == 0 {
                    DispatchQueue.main.async {
                        self?.carrier = "socket 载体"
                        self?.detail = "socket 通道已起（Terminus 同款）：后面读写不再建模型"
                    }
                    return
                }
            }
        }
    }

    /// 设置页手动重试：返回 (是否成功, 载体名)
    func retryCarrierNow(_ done: @escaping (Bool) -> Void) {
        queue.async { [weak self] in
            let rc = Int(ds_resume_carrier())
            DispatchQueue.main.async {
                if rc == 0 {
                    self?.carrier = "socket 载体"
                    self?.detail = "socket 通道已起（Terminus 同款）：后面读写不再建模型"
                }
                done(rc == 0)
            }
        }
    }

    /// 系统 Tab：重扫游戏侧偏移（QZ-UpdateHunter）
    func rescanOffsets() -> Int32 {
        return qz_off_scan(UInt32(pid), pmap, base)
    }

    private func startTimer() {
        timer?.cancel()
        let t = DispatchSource.makeTimerSource(queue: queue)
        t.schedule(deadline: .now() + 0.2, repeating: 0.008)
        t.setEventHandler { [weak self] in self?.tick() }
        t.resume()
        timer = t
    }

    // MARK: 帧循环（1-120 帧）

    private func tick() {
        if !kernelReady || phase == .idle || phase == .injecting { return }
        if busy { return }
        let now = CACurrentMediaTime()
        if phase == .armed {
            if now - lastScan < 1.0 { return }
            lastScan = now
            busy = true
            defer { busy = false }
            pickAndAttach()
            return
        }
        guard phase == .running else { return }
        let ud = UserDefaults.standard
        let rawFps = ud.object(forKey: "qcFps") == nil ? 30.0 : ud.double(forKey: "qcFps")
        let fps = max(1.0, min(120.0, rawFps))
        if now - lastScan < 1.0 / fps { return }
        lastScan = now
        busy = true
        defer { busy = false }
        guard pid != 0, pmap != 0, base != 0 else { return }

        let n = Int(qz_live_boxes(UInt32(pid), pmap, base, &boxBuf, 32))
        if n < 0 {
            failCount += 1
            if failCount >= 600 {
                failCount = 0
                resetGame()
                DispatchQueue.main.async {
                    self.phase = .armed
                    self.status = "游戏断开了 · 继续待命"
                    self.detail = "再开和平精英，自动接上"
                    self.hits = []
                    self.hitCount = 0
                }
            }
            return
        }
        failCount = 0

        var boxes: [QZBox] = []
        boxes.reserveCapacity(n)
        for i in 0..<n {
            var b = boxBuf[i]
            let nm: String = withUnsafePointer(to: &b.name) { ptr in
                ptr.withMemoryRebound(to: CChar.self, capacity: 24) { String(cString: $0) }
            }
            let dist = Double(b.dist)
            let h = max(60.0, min(240.0, 6000.0 / max(dist, 8.0)))
            let w = max(30.0, h * 0.45)
            let rect = CGRect(x: Double(b.sx) - w / 2, y: Double(b.sy) - h, width: w, height: h)
            boxes.append(QZBox(id: b.addr, rect: rect, name: nm,
                               hp: Double(b.hp), hpMax: Double(b.hpmax), dist: dist,
                               enemy: b.enemy != 0, isSelf: b.is_self != 0, team: b.team))
        }
        boxes.sort { $0.dist < $1.dist }
        // 对局识别：屏内有除自己以外的人 → 在对局里；只有自己/没人 → 大厅/结算
        let inMatch = boxes.contains { !$0.isSelf }
        if inMatch && now - lastMatchLog > 1.0 {
            lastMatchLog = now
            print("[tick] inMatch n=\(n) cnt=\(boxes.count)")
        }
        if now - lastUI >= 0.066 {
        lastUI = now
        DispatchQueue.main.async {
            if inMatch {
                self.hits = boxes
                self.hitCount = boxes.count
                self.lastNote = "屏内 \(boxes.count) 人"
                if self.phase == .running {
                    self.status = "对局中 · 绘制中"
                    self.detail = "PID \(self.pid) · 屏内 \(boxes.count)"
                }
            } else {
                self.hits = []
                self.hitCount = 0
                self.lastNote = "不在对局（大厅 / 结算）· 进对局自动画"
                if self.phase == .running {
                    self.status = "等待对局…"
                    self.detail = "进对局自动开画，退出自动停"
                }
            }
            self.inMatch = inMatch
        }
        }
        pushOverlay(inMatch ? boxes : [])
    }

    // 待命时每秒找一次游戏进程 → 挂接 → 读基址
    private func pickAndAttach() {
        var gpid: Int32 = 0
        let list = qzListProcesses()
        if let hit = list.first(where: { $0.name.lowercased().hasPrefix("shadowtracker") }) {
            gpid = hit.pid
        } else if list.isEmpty {
            var buf = [CChar](repeating: 0, count: 64)
            var p: Int32 = 0
            qz_krw_verbose(0)
            let found = qz_find_game_proc(&p, &buf, Int32(buf.count))
            qz_krw_verbose(1)
            if found == 1 && p > 0 { gpid = p }
        }
        if gpid == 0 {
            if pid != 0 { resetGame() }
            DispatchQueue.main.async {
                self.hits = []
                self.hitCount = 0
            }
            return
        }
        var pm: UInt64 = 0
        qz_krw_verbose(0)
        let rc1 = Int(krw_pid_pmap(UInt32(gpid), &pm))
        qz_krw_verbose(1)
        guard rc1 == 0, pm != 0 else {
            DispatchQueue.main.async { self.detail = "挂接失败 rc=\(rc1)，下一秒重试" }
            return
        }
        var b: UInt64 = 0
        var sz: UInt64 = 0
        var rc2 = 0
        if baseCachePid == gpid, baseCache != 0 {
            var hdr: UInt64 = 0
            if krw_pid_read_in_pmap(pm, baseCache, &hdr, 8) == 0, (hdr & 0xffffffff) == 0xfeedfacf {
                b = baseCache; sz = baseCacheSize; rc2 = 1
            }
        }
        if rc2 != 1 {
            qz_krw_verbose(0)
            rc2 = Int(qz_find_main_image(UInt32(gpid), pm, &b, &sz))
            qz_krw_verbose(1)
        }
        guard rc2 == 1, b != 0 else {
            DispatchQueue.main.async { self.detail = "读基址失败 rc=\(rc2)，下一秒重试" }
            return
        }
        baseCachePid = gpid; baseCache = b; baseCacheSize = sz
        pid = gpid
        pmap = pm
        base = b

        var scw = 0.0, sch = 0.0, ss = 3.0
        DispatchQueue.main.sync {
            let sbd = UIScreen.main.bounds
            let sc = UIScreen.main.scale
            scw = Double(max(sbd.width, sbd.height) * sc)
            sch = Double(min(sbd.width, sbd.height) * sc)
            ss = Double(sc)
        }
        screenScale = ss
        qz_set_screen(scw, sch)

        let ud = UserDefaults.standard
        let notify = ud.object(forKey: "qcNotify") == nil ? true : ud.bool(forKey: "qcNotify")
        DispatchQueue.main.async {
            self.screenW = scw
            self.screenH = sch
            self.gamePid = gpid
            self.phase = .running
            self.status = "运行中 · 已接上"
            self.detail = "PID \(gpid)"
            self.lastScan = 0
        }
    }

    // MARK: 悬浮窗推送

    private func pushOverlay(_ boxes: [QZBox]) {
        let ud = UserDefaults.standard
        let on = ud.object(forKey: "qcOverlay") == nil ? true : ud.bool(forKey: "qcOverlay")
        if !on { return }
        // 悬浮窗刷新率可调（qcOvHz，默认 5Hz）；远程调用要省着用
        let ovHzRaw = ud.object(forKey: "qcOvHz") == nil ? 5.0 : ud.double(forKey: "qcOvHz")
        let ovHz = max(1.0, min(60.0, ovHzRaw))
        let nowOv = CACurrentMediaTime()
        if nowOv - lastOvPush < 1.0 / ovHz { return }
        lastOvPush = nowOv
        guard let proc = laramgr.shared.sbProc, laramgr.shared.rcready, ovReady else {
            requestOverlay()
            return
        }
        let onlyEnemy = ud.bool(forKey: "qcOnlyEnemy")
        let maxDist = ud.double(forKey: "qcMaxDist")
        var rects: [Float] = []
        rects.reserveCapacity(boxes.count * 4)
        let sc = Float(screenScale > 0 ? screenScale : 3.0)
        for b in boxes {
            if onlyEnemy && !b.enemy { continue }
            if maxDist > 0 && b.dist > maxDist { continue }
            rects.append(Float(b.rect.minX) / sc)
            rects.append(Float(b.rect.minY) / sc)
            rects.append(Float(b.rect.width) / sc)
            rects.append(Float(b.rect.height) / sc)
        }
        if rects == lastRects { return }
        lastRects = rects
        let cnt = Int32(rects.count / 4)
        _ = qz_ov_update(proc, ovHandle, rects, cnt)
    }

    private func requestOverlay() {
        if ovReady { return }
        let now = CACurrentMediaTime()
        if now - lastOverlayTry < 3 { return }
        lastOverlayTry = now
        DispatchQueue.main.async {
            let m = laramgr.shared
            guard m.dsready else { return }
            if m.rcready, let proc = m.sbProc {
                let h = qz_ov_create(proc, 32)
                if h != 0 {
                    self.ovHandle = h
                    self.ovReady = true
                    self.detail = "悬浮窗已挂上（看游戏画面）"
                } else {
                    self.detail = "悬浮窗创建失败（远端没回话）"
                }
            } else if !m.rcrunning {
                self.detail = "正在连 SpringBoard（RemoteCall）…"
                print("[ov] rcinit call ds=\(m.dsready) rc=\(m.rcready) run=\(m.rcrunning)")
                m.rcinit(process: "SpringBoard") { ok in
                    if ok { self.lastOverlayTry = 0 } else {
                        DispatchQueue.main.async { self.detail = "RemoteCall 初始化失败（见日志）" }
                    }
                }
            }
        }
    }

    private func resetGame() {
        pid = 0
        pmap = 0
        base = 0
        DispatchQueue.main.async { self.gamePid = 0 }
    }

    // MARK: 解析

    static func gameRunning() -> Bool {
        let list = qzListProcesses()
        if list.contains(where: { $0.name.lowercased().hasPrefix("shadowtracker") }) { return true }
        if list.isEmpty, laramgr.shared.dsready {
            var buf = [CChar](repeating: 0, count: 64)
            var p: Int32 = 0
            qz_krw_verbose(0)
            let hit = qz_find_game_proc(&p, &buf, Int32(buf.count))
            qz_krw_verbose(1)
            return hit == 1 && p > 0
        }
        return false
    }

    func diagnosticsText() -> String {
        let all = QZCheatEngine.tailLines(bytes: 256 * 1024)
        let keys = ["SOCKET_CARRIER", "PTOV", "MTE", "socket", "carrier", "载体", "KRW_ERROR", "BAND_GUARD", "SLIDE", "libkrw", "remote call", "RemoteCall", "rcinit", "(rc", "rc.term"]
        let hits = all.filter { line in
            if line.contains("kread T=") || line.contains("model file") || line.contains("model load ret") || line.contains("kr clone") || line.contains("model load rotate") || line.contains("rotated daemon") { return false }
            return keys.contains { line.contains($0) }
        }
        let head = "carrier=\(carrier) pid=\(gamePid) hit=\(hitCount) loads=\(ds_krw_load_count())"
        return ([head] + Array(hits.suffix(120))).joined(separator: "\n")
    }

    static func tailLines(bytes: UInt64) -> [String] {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let url = docs.appendingPathComponent("lara.log")
        guard let fh = try? FileHandle(forReadingFrom: url) else { return [] }
        defer { try? fh.close() }
        let size = (try? fh.seekToEnd()) ?? 0
        let start = size > bytes ? size - bytes : 0
        try? fh.seek(toOffset: start)
        let data = (try? fh.readToEnd()) ?? Data()
        guard let text = String(data: data, encoding: .utf8) else { return [] }
        return text.split(separator: "\n").map(String.init)
    }

    static func hexAddr(_ line: String) -> UInt64? {
        guard let r = line.range(of: " 0x") else { return nil }
        let rest = line[r.upperBound...]
        let digits = rest.prefix(16).prefix { $0.isHexDigit }
        guard digits.count >= 6 else { return nil }
        return UInt64(digits, radix: 16)
    }

    static func token(_ line: String, key: String, enders: String = " ") -> String? {
        guard let r = line.range(of: key) else { return nil }
        let rest = line[r.upperBound...]
        let stop = rest.firstIndex(where: { $0 == " " || $0 == ")" || enders.contains($0) }) ?? rest.endIndex
        return String(rest[..<stop])
    }

    static func parse(lines all: [String], screenW: Double, screenH: Double) -> (boxes: [QZBox], note: String) {
        // 只取最近一次扫描块：最后一个 [one] === 一键扫描 === 之后
        var start = 0
        for i in all.indices where all[i].hasPrefix("[one] === 一键扫描 ===") { start = i }
        let lines = all.count > start ? Array(all[start...]) : []

        var infos: [UInt64: OneInfo] = [:]
        var selfTeam: Int32 = -1
        var total = 0
        var w2s: [(UInt64, Double, CGPoint)] = []

        for line in lines {
            if line.hasPrefix("[one] 人["), let addr = hexAddr(line) {
                var info = OneInfo()
                info.isSelf = line.contains("[我]")
                if let r = line.range(of: "名="), let e = line.range(of: " HP=", range: r.upperBound..<line.endIndex) {
                    info.name = String(line[r.upperBound..<e.lowerBound])
                }
                if let hp = token(line, key: "HP=") {
                    let parts = hp.split(separator: "/")
                    if parts.count == 2 {
                        info.hp = Double(parts[0]) ?? 0
                        info.hpMax = Double(parts[1]) ?? 0
                    }
                }
                if let t = token(line, key: "队ID=") { info.team = Int32(t) ?? -1 }
                if let d = token(line, key: "距=", enders: "m") { info.dist = Double(d) ?? 0 }
                if let s = token(line, key: "态=") { info.state = Int32(s) ?? 0 }
                infos[addr] = info
                total += 1
                if info.isSelf { selfTeam = info.team }
            } else if line.hasPrefix("[w2s] 人["), line.contains("屏幕内"), let addr = hexAddr(line) {
                guard let r = line.range(of: "屏=(") else { continue }
                let rest = line[r.upperBound...]
                guard let close = rest.firstIndex(of: ")") else { continue }
                let parts = rest[..<close].split(separator: ",")
                guard parts.count == 2,
                      let x = Double(parts[0].trimmingCharacters(in: .whitespaces)),
                      let y = Double(parts[1].trimmingCharacters(in: .whitespaces)) else { continue }
                if x < 0 || y < 0 || x > screenW || y > screenH { continue }
                let dist = Double(token(line, key: "距=", enders: "m") ?? "") ?? 0
                w2s.append((addr, dist, CGPoint(x: x, y: y)))
            }
        }

        var boxes: [QZBox] = []
        boxes.reserveCapacity(w2s.count)
        for (addr, dist, pt) in w2s {
            let info = infos[addr] ?? OneInfo()
            let d = info.dist > 0 ? info.dist : dist
            let h = max(60.0, min(240.0, 6000.0 / max(d, 8.0)))
            let w = max(30.0, h * 0.45)
            let rect = CGRect(x: pt.x - w / 2, y: pt.y - h, width: w, height: h)
            let enemy = !info.isSelf && (selfTeam < 0 || info.team != selfTeam)
            boxes.append(QZBox(id: addr, rect: rect, name: info.name,
                               hp: info.hp, hpMax: info.hpMax, dist: d,
                               enemy: enemy, isSelf: info.isSelf, team: info.team))
        }
        boxes.sort { $0.dist < $1.dist }
        let note = "扫到 \(total) 人 · 屏内 \(boxes.count) 人"
        return (boxes, note)
    }
}

// MARK: - 主界面

struct QZCheatView: View {
    @EnvironmentObject private var mgr: laramgr
    @StateObject private var eng = QZCheatEngine()

    @AppStorage("qcShowPreview") private var showPreview = true
    @AppStorage("qcShowName") private var showName = true
    @AppStorage("qcShowHP") private var showHP = true
    @AppStorage("qcShowDist") private var showDist = true
    @AppStorage("qcOnlyEnemy") private var onlyEnemy = false
    @AppStorage("qcMaxDist") private var maxDist = 0.0
    @AppStorage("qcFps") private var fps = 30.0
    @AppStorage("qcOvHz") private var ovHz = 5.0
    @AppStorage("qcOverlay") private var overlayOn = true
    @AppStorage("qcHideProc") private var hideProc = true
    @AppStorage("qcAutoWait") private var autoWait = true
    @AppStorage("qcKeepAlive") private var keepAlive = true
    @AppStorage("qcNotify") private var notify = true
    @AppStorage("qcBoxStyle") private var boxStyle = 0
    @AppStorage("qcTheme") private var theme = 0
    @AppStorage("qcLineW") private var lineW = 1.6
    @AppStorage("qcRayStyle") private var rayStyle = 0
    @AppStorage("qcTeamStyle") private var teamStyle = 1
    @AppStorage("qcOpacity") private var opacity = 1.0
    @AppStorage("qcShowSelf") private var showSelf = true
    @AppStorage("qcHpPos") private var hpPos = 0
    @AppStorage("qcLabelPos") private var labelPos = 0
    @AppStorage("qcTextSize") private var textSize = 9.0
    @AppStorage("qcTextMode") private var textMode = 0
    @AppStorage("qcTextColor") private var textColorIdx = 0
    @AppStorage("qcHpStyle") private var hpStyle = 0
    @AppStorage("qcHpThick") private var hpThick = 3.0
    @AppStorage("qcHpColor") private var hpColorIdx = 0
    @AppStorage("qcBoxMat") private var boxMat = 0
    @AppStorage("qcHpMat") private var hpMat = 0
    @AppStorage("qcShowHpPct") private var showHpPct = false
    @AppStorage("qcBgTheme") private var bgTheme = 2
    @AppStorage("qcLang") private var langMode = 0

    @State private var tab = 0
    @State private var showImport = false
    @State private var profileMsg = ""
    @State private var sysMsg = ""

    private let tabs = ["绘制", "性能", "防检", "后台", "系统"]
    private let tabIcons = ["scope", "speedometer", "shield.lefthalf.filled", "moon.stars.fill", "gearshape.fill"]

    private var shown: [QZBox] {
        eng.hits.filter { b in
            if !showSelf && b.isSelf { return false }
            if onlyEnemy && !b.enemy { return false }
            if maxDist > 0 && b.dist > maxDist { return false }
            return true
        }
    }

    var body: some View {
        ZStack {
            QZBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    header
                    statusCard
                    if eng.phase == .injecting {
                        injectRing
                    } else {
                        mainButton
                    }
                    moduleGrid
                    if showPreview { previewCard }
                    moduleTabs
                    tabPanel
                    footer
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 44)
            }
        }
        .sheet(isPresented: $showImport) { importSheet }
        .onChange(of: mgr.dsready) { ok in
            if ok { eng.onKernelReady() }
        }
        .onAppear { QZNotifier.shared.setup() }
    }

    // MARK: 顶栏

    private var header: some View {
        HStack(spacing: 11) {
            Text("VK")
                .font(.system(size: 16, weight: .black, design: .monospaced))
                .foregroundColor(QZ.text)
                .frame(width: 42, height: 42)
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
                )
            VStack(alignment: .leading, spacing: 2) {
                Text("Van-内核")
                    .font(.system(size: 22, weight: .heavy))
                    .foregroundColor(.white)
                Text("VAN KERNEL · 和平精英")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundColor(QZ.faint)
            }
            Spacer()
            HStack(spacing: 5) {
                Circle().fill(stateColor).frame(width: 7, height: 7)
                Text(stateText)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(stateColor)
            }
            .padding(.horizontal, 9).padding(.vertical, 6)
            .background(Capsule().fill(Color.white.opacity(0.06)))
        }
    }

    private var stateText: String {
        switch eng.phase {
        case .running: return "运行中"
        case .armed: return "待命"
        case .injecting: return "注入中"
        default: return mgr.dsready ? "已就绪" : "待机"
        }
    }

    private var stateColor: Color {
        switch eng.phase {
        case .running: return QZ.neon
        case .armed: return QZ.cyan
        case .injecting: return QZ.amber
        default: return mgr.dsready ? QZ.neon : QZ.faint
        }
    }

    // MARK: 状态卡

    private var statusCard: some View {
        QZPanel {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text(eng.status)
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                    Spacer()
                    Text("STATUS")
                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                        .foregroundColor(QZ.faint)
                }
                Text(eng.detail)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(QZ.dim)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    chip("内核", mgr.dsready ? "就绪" : "未注入", mgr.dsready ? QZ.neon : QZ.faint)
                    chip("载体", eng.carrier, eng.carrier == "socket 载体" ? QZ.neon : (eng.carrier == "ANE 直读" ? QZ.amber : QZ.faint))
                    chip("进程", eng.gamePid > 0 ? "PID \(eng.gamePid)" : "—", QZ.cyan)
                    chip("屏内", "\(eng.hitCount)", QZ.violet)
                }
            }
        }
    }

    private func chip(_ k: String, _ v: String, _ c: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(k).font(.system(size: 9)).foregroundColor(QZ.faint)
            Text(v).font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundColor(c)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.white.opacity(0.05)))
    }

    // MARK: 主按钮

    private var mainButton: some View {
        Group {
            if eng.phase == .armed || eng.phase == .running {
                Button { eng.stop() } label: {
                    Text(qzT("停止外挂")).font(.system(size: 20, weight: .heavy)).frame(maxWidth: .infinity).padding(.vertical, 16)
                }
                .buttonStyle(QZPrimaryButtonStyle(tint: QZ.danger))
            } else if eng.phase == .injecting {
                Button { } label: {
                    Text(qzT("注入内核中…")).font(.system(size: 20, weight: .heavy)).frame(maxWidth: .infinity).padding(.vertical, 16)
                }
                .buttonStyle(QZPrimaryButtonStyle(tint: QZ.faint))
                .disabled(true)
            } else {
                Button {
                    if !QZSupportIndex.isLocalSupported() || !lara_profile_ready() {
                        showImport = true
                    } else {
                        eng.start()
                    }
                } label: {
                    Text(qzT("一键开启")).font(.system(size: 20, weight: .heavy)).frame(maxWidth: .infinity).padding(.vertical, 16)
                }
                .buttonStyle(QZPrimaryButtonStyle(tint: QZ.neon))
            }
        }
    }

    // MARK: 注入圆环进度

    private var injectRing: some View {
        QZPanel {
            VStack(spacing: 14) {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.07), lineWidth: 11)
                        .frame(width: 176, height: 176)
                    Circle()
                        .trim(from: 0, to: CGFloat(max(0.015, min(1.0, mgr.dsprogress))))
                        .stroke(
                            AngularGradient(colors: [QZ.neon, QZ.cyan, QZ.violet, QZ.neon], center: .center),
                            style: StrokeStyle(lineWidth: 11, lineCap: .round)
                        )
                        .frame(width: 176, height: 176)
                        .rotationEffect(.degrees(-90))
                        .animation(.easeInOut(duration: 0.35), value: mgr.dsprogress)
                    VStack(spacing: 3) {
                        Text("\(Int(mgr.dsprogress * 100))%")
                            .font(.system(size: 36, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                        Text("注入中")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(QZ.neon)
                    }
                }
                Text(mgr.dsstatus.isEmpty ? "准备注入…" : mgr.dsstatus)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(QZ.text)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
        }
    }

    // MARK: 模块面板

    private var moduleGrid: some View {
        QZPanel("模块", icon: "square.grid.2x2.fill", tint: QZ.cyan) {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                moduleTile("内核注入", mgr.dsready ? "已就绪" : (eng.phase == .injecting ? "注入中" : "待机"),
                           mgr.dsready ? QZ.neon : QZ.faint, "cpu")
                moduleTile("透视绘制", eng.phase == .running ? "屏内 \(eng.hitCount)" : "待命",
                           eng.phase == .running ? QZ.cyan : QZ.faint, "eye")
                moduleTile("游戏悬浮窗", overlayOn ? "已开启" : "已关闭",
                           overlayOn ? QZ.violet : QZ.faint, "rectangle.on.rectangle")
                moduleTile("进程隐身", hideProc ? "已开启" : "已关闭",
                           hideProc ? QZ.amber : QZ.faint, "eye.slash")
            }
        }
    }

    private func moduleTile(_ name: String, _ state: String, _ color: Color, _ icon: String) -> some View {
        HStack(spacing: 9) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(color)
                .frame(width: 26, height: 26)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(color.opacity(0.14)))
            VStack(alignment: .leading, spacing: 1) {
                Text(name).font(.system(size: 11, weight: .semibold)).foregroundColor(QZ.text)
                Text(state).font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundColor(color)
            }
            Spacer(minLength: 0)
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white.opacity(0.04)))
    }

    // MARK: 屏内预览

    private var previewCard: some View {
        QZPanel("屏内预览", icon: "viewfinder", tint: QZ.cyan) {
            GeometryReader { geo in
                let w = max(1.0, eng.screenW)
                let h = max(1.0, eng.screenH)
                let s = geo.size.width / w
                ZStack(alignment: .topLeading) {
                    Rectangle().fill(Color.black.opacity(0.55))
                    Rectangle().strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
                    if shown.isEmpty {
                        Text(eng.phase == .running ? "这一轮屏内没扫到人" : "还没进游戏：进游戏自动接上后这里出框")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(QZ.faint)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    ForEach(shown) { b in boxView(b, s: s, W: geo.size.width, H: geo.size.height) }
                }
            }
            .aspectRatio(max(0.1, eng.screenW / eng.screenH), contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }

    @ViewBuilder
    private func boxView(_ b: QZBox, s: CGFloat, W: CGFloat, H: CGFloat) -> some View {
        let w = max(2.0, b.rect.width * s)
        let h = max(2.0, b.rect.height * s)
        let cx = b.rect.midX * s
        let topY = b.rect.minY * s
        let bottomY = b.rect.maxY * s
        let base: Color = b.isSelf ? QZ.cyan : (b.enemy ? QZ.accent(theme) : QZ.amber)
        let color = base.opacity(max(0.25, min(1.0, opacity)))
        let lw = CGFloat(max(1.0, min(3.0, lineW)))

        if rayStyle == 1 {
            Path { p in
                p.move(to: CGPoint(x: W / 2, y: 0))
                p.addLine(to: CGPoint(x: cx, y: topY))
            }
            .stroke(color.opacity(0.55), lineWidth: 1)
        } else if rayStyle == 2 {
            Path { p in
                p.move(to: CGPoint(x: W / 2, y: H))
                p.addLine(to: CGPoint(x: cx, y: bottomY))
            }
            .stroke(color.opacity(0.55), lineWidth: 1)
        }

        if boxStyle == 1 {
            Path { p in
                let L = max(4.0, min(w, h) * 0.28)
                let x0 = cx - w / 2, x1 = cx + w / 2
                let y0 = topY, y1 = topY + h
                p.move(to: CGPoint(x: x0, y: y0 + L)); p.addLine(to: CGPoint(x: x0, y: y0)); p.addLine(to: CGPoint(x: x0 + L, y: y0))
                p.move(to: CGPoint(x: x1 - L, y: y0)); p.addLine(to: CGPoint(x: x1, y: y0)); p.addLine(to: CGPoint(x: x1, y: y0 + L))
                p.move(to: CGPoint(x: x1, y: y1 - L)); p.addLine(to: CGPoint(x: x1, y: y1)); p.addLine(to: CGPoint(x: x1 - L, y: y1))
                p.move(to: CGPoint(x: x0 + L, y: y1)); p.addLine(to: CGPoint(x: x0, y: y1)); p.addLine(to: CGPoint(x: x0, y: y1 - L))
            }
            .stroke(color, lineWidth: lw)
        } else if boxStyle == 2 {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .stroke(color, lineWidth: lw)
                .frame(width: w, height: h)
                .position(x: cx, y: topY + h / 2)
        } else if boxStyle == 3 {
            Path { p in
                p.move(to: CGPoint(x: cx, y: topY))
                p.addLine(to: CGPoint(x: cx + w / 2, y: topY + h / 2))
                p.addLine(to: CGPoint(x: cx, y: bottomY))
                p.addLine(to: CGPoint(x: cx - w / 2, y: topY + h / 2))
                p.closeSubpath()
            }
            .stroke(color, lineWidth: lw)
        } else if boxStyle == 4 {
            Ellipse()
                .stroke(color, lineWidth: lw)
                .frame(width: w, height: h)
                .position(x: cx, y: topY + h / 2)
        } else if boxStyle == 5 {
            Path { p in
                p.move(to: CGPoint(x: cx, y: bottomY))
                p.addLine(to: CGPoint(x: cx - w / 2, y: topY))
                p.addLine(to: CGPoint(x: cx + w / 2, y: topY))
                p.closeSubpath()
            }
            .stroke(color, lineWidth: lw)
        } else if boxStyle == 6 {
            Path { p in
                let x0 = cx - w / 2 - 2, x1 = cx + w / 2 + 2
                p.move(to: CGPoint(x: x0, y: topY)); p.addLine(to: CGPoint(x: x0, y: bottomY))
                p.move(to: CGPoint(x: x1, y: topY)); p.addLine(to: CGPoint(x: x1, y: bottomY))
            }
            .stroke(color, lineWidth: lw)
        } else {
            Rectangle()
                .stroke(color, lineWidth: lw)
                .frame(width: w, height: h)
                .position(x: cx, y: topY + h / 2)
        }

        if boxMat == 1 {
            Rectangle().stroke(color.opacity(0.85), lineWidth: lw + 1.5)
                .frame(width: w + 3, height: h + 3)
                .position(x: cx, y: topY + h / 2)
                .blur(radius: 3.5)
        } else if boxMat == 2 {
            Rectangle().stroke(Color.white.opacity(0.35), lineWidth: 1)
                .frame(width: w - 2, height: h - 2)
                .position(x: cx, y: topY + h / 2)
        } else if boxMat == 3 {
            Rectangle().stroke(color.opacity(0.6), lineWidth: max(1, lw - 0.6))
                .frame(width: w - 4, height: h - 4)
                .position(x: cx, y: topY + h / 2)
        }

        if teamStyle == 2 && b.team >= 0 {
            Circle().fill(teamColor(b.team)).frame(width: 7, height: 7)
                .position(x: cx - w / 2 - 7, y: topY + 7)
        }

        if showHP && b.hpMax > 0 {
            let frac = max(0.0, min(1.0, b.hp / b.hpMax))
            let hpCol = elemColor(hpColorIdx)
            let th = CGFloat(max(2.0, min(8.0, hpThick)))
            if hpPos == 1 {
                Rectangle().fill(Color.black.opacity(0.55))
                    .frame(width: th, height: h)
                    .position(x: cx - w / 2 - th / 2 - 2, y: topY + h / 2)
                Rectangle().fill(hpCol)
                    .frame(width: th, height: max(1, h * frac))
                    .position(x: cx - w / 2 - th / 2 - 2, y: bottomY - max(1, h * frac) / 2)
                    .shadow(color: hpMat == 1 ? hpCol : .clear, radius: hpMat == 1 ? 3 : 0)
                if hpStyle == 1 {
                    ForEach(1..<4, id: \.self) { k in
                        Rectangle().fill(Color.black.opacity(0.9))
                            .frame(width: th, height: 1)
                            .position(x: cx - w / 2 - th / 2 - 2, y: bottomY - h * CGFloat(k) / 4)
                    }
                }
            } else {
                Rectangle().fill(Color.black.opacity(0.55))
                    .frame(width: w, height: th)
                    .position(x: cx, y: bottomY + th / 2 + 1)
                Rectangle().fill(hpCol)
                    .frame(width: max(1, w * frac), height: th)
                    .position(x: cx - w * (1 - frac) / 2, y: bottomY + th / 2 + 1)
                    .shadow(color: hpMat == 1 ? hpCol : .clear, radius: hpMat == 1 ? 3 : 0)
                if hpStyle == 1 {
                    ForEach(1..<4, id: \.self) { k in
                        Rectangle().fill(Color.black.opacity(0.9))
                            .frame(width: 1, height: th)
                            .position(x: cx - w / 2 + w * CGFloat(k) / 4, y: bottomY + th / 2 + 1)
                    }
                }
            }
            if hpStyle == 2 {
                Text(String(format: "%.0f", b.hp))
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundColor(hpCol)
                    .fixedSize()
                    .position(x: cx, y: hpPos == 1 ? topY + h / 2 : bottomY + th / 2 + 1)
            }
        }
        if showName || showDist || teamStyle == 1 || showHpPct {
            let p = labelParts(b)
            let tc = textColor(textColorIdx)
            let ts = CGFloat(max(7.0, min(14.0, textSize)))
            if textMode == 1 {
                Text(p.0)
                    .font(.system(size: ts, weight: .bold, design: .rounded))
                    .foregroundColor(tc)
                    .fixedSize()
                    .position(x: cx, y: labelPos == 1 ? bottomY + 10 + ts : topY - 8 - ts)
                Text(p.1)
                    .font(.system(size: ts, weight: .bold, design: .monospaced))
                    .foregroundColor(tc)
                    .fixedSize()
                    .position(x: cx, y: labelPos == 1 ? bottomY + 10 : topY - 8)
            } else {
                Text([p.0, p.1].filter { !$0.isEmpty }.joined(separator: " "))
                    .font(.system(size: ts, weight: .bold, design: .monospaced))
                    .foregroundColor(tc)
                    .fixedSize()
                    .position(x: cx, y: labelPos == 1 ? bottomY + 10 : topY - 8)
            }
        }
    }

    private func labelParts(_ b: QZBox) -> (String, String) {
        var top = ""
        if showName { top = b.name.isEmpty ? "敌人" : b.name }
        if teamStyle == 1 && b.team >= 0 { top += " 队\(b.team)" }
        var bottom = ""
        if showDist { bottom = String(format: "%.0fm", b.dist) }
        if showHpPct && b.hpMax > 0 { bottom += String(format: " %.0f%%", b.hp / b.hpMax * 100) }
        return (top, bottom)
    }

    private func elemColor(_ idx: Int) -> Color {
        switch idx {
        case 1: return QZ.neon
        case 2: return QZ.danger
        case 3: return .white
        case 4: return QZ.amber
        default: return QZ.accent(theme)
        }
    }

    private func textColor(_ idx: Int) -> Color {
        switch idx {
        case 1: return .white
        case 2: return QZ.amber
        case 3: return QZ.danger
        default: return QZ.accent(theme)
        }
    }

    private func teamColor(_ t: Int32) -> Color {
        let pal: [Color] = [QZ.neon, QZ.cyan, QZ.violet, QZ.amber, QZ.danger]
        return pal[abs(Int(t)) % pal.count]
    }

    // MARK: 底部模块 Tab

    private var moduleTabs: some View {
        HStack(spacing: 6) {
            ForEach(0..<tabs.count, id: \.self) { i in
                Button { tab = i } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tabIcons[i]).font(.system(size: 12, weight: .bold))
                        Text(qzT(tabs[i])).font(.system(size: 10, weight: .bold))
                    }
                    .foregroundColor(tab == i ? Color(red: 0.02, green: 0.09, blue: 0.11) : QZ.dim)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(tab == i ? QZ.neon : Color.white.opacity(0.05))
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder
    private var tabPanel: some View {
        switch tab {
        case 0: drawPanel
        case 1: perfPanel
        case 2: stealthPanel
        case 3: bgPanel
        default: sysPanel
        }
    }

    private func toggleRow(_ title: String, _ sub: String, isOn: Binding<Bool>, tint: Color = QZ.neon) -> some View {
        Toggle(isOn: isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(qzT(title)).font(.system(size: 13, weight: .semibold)).foregroundColor(QZ.text)
                if !sub.isEmpty {
                    Text(qzT(sub)).font(.system(size: 10)).foregroundColor(QZ.faint)
                }
            }
        }
        .toggleStyle(QZSwitch(tint: tint))
    }

    private var drawPanel: some View {
        QZPanel("绘制模块", icon: "scope", tint: QZ.cyan) {
            VStack(spacing: 12) {
                toggleRow("屏内预览", "主界面里的雷达预览", isOn: $showPreview, tint: QZ.cyan)
                toggleRow("名字", "", isOn: $showName)
                toggleRow("血条", "", isOn: $showHP)
                toggleRow("距离", "", isOn: $showDist)
                toggleRow("只画敌人", "不显示队友和自己", isOn: $onlyEnemy, tint: QZ.amber)
                VStack(alignment: .leading, spacing: 6) {
                    Text("距离上限").font(.system(size: 12, weight: .semibold)).foregroundColor(QZ.text)
                    HStack(spacing: 6) {
                        distChip("不限", 0)
                        distChip("100 m", 100)
                        distChip("200 m", 200)
                        distChip("400 m", 400)
                        distChip("800 m", 800)
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("框样式").font(.system(size: 12, weight: .semibold)).foregroundColor(QZ.text)
                    HStack(spacing: 6) {
                        optChip("方框", boxStyle == 0, QZ.cyan) { boxStyle = 0 }
                        optChip("四角", boxStyle == 1, QZ.cyan) { boxStyle = 1 }
                        optChip("圆角", boxStyle == 2, QZ.cyan) { boxStyle = 2 }
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("主题色").font(.system(size: 12, weight: .semibold)).foregroundColor(QZ.text)
                    HStack(spacing: 6) {
                        optChip("荧光绿", theme == 0, QZ.neon) { theme = 0 }
                        optChip("冰蓝", theme == 1, QZ.cyan) { theme = 1 }
                        optChip("电紫", theme == 2, QZ.violet) { theme = 2 }
                        optChip("琥珀", theme == 3, QZ.amber) { theme = 3 }
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("框材质").font(.system(size: 12, weight: .semibold)).foregroundColor(QZ.text)
                    HStack(spacing: 6) {
                        optChip("实线", boxMat == 0, QZ.cyan) { boxMat = 0 }
                        optChip("霓虹", boxMat == 1, QZ.cyan) { boxMat = 1 }
                        optChip("玻璃", boxMat == 2, QZ.cyan) { boxMat = 2 }
                        optChip("双线", boxMat == 3, QZ.cyan) { boxMat = 3 }
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("血条材质").font(.system(size: 12, weight: .semibold)).foregroundColor(QZ.text)
                    HStack(spacing: 6) {
                        optChip("玻璃", hpMat == 0, QZ.cyan) { hpMat = 0 }
                        optChip("霓虹", hpMat == 1, QZ.cyan) { hpMat = 1 }
                        optChip("细线", hpMat == 2, QZ.cyan) { hpMat = 2 }
                        optChip("分段", hpMat == 3, QZ.cyan) { hpMat = 3 }
                    }
                }
                toggleRow("血量百分比", "名字旁边显示 85%", isOn: $showHpPct)
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("线宽").font(.system(size: 12, weight: .semibold)).foregroundColor(QZ.text)
                        Spacer()
                        Text(String(format: "%.1f", lineW))
                            .font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundColor(QZ.cyan)
                    }
                    Slider(value: $lineW, in: 1...3, step: 0.2).accentColor(QZ.cyan)
                }
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("透明度").font(.system(size: 12, weight: .semibold)).foregroundColor(QZ.text)
                        Spacer()
                        Text(String(format: "%.0f%%", opacity * 100))
                            .font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundColor(QZ.cyan)
                    }
                    Slider(value: $opacity, in: 0.3...1.0, step: 0.05).accentColor(QZ.cyan)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("射线").font(.system(size: 12, weight: .semibold)).foregroundColor(QZ.text)
                    HStack(spacing: 6) {
                        optChip("关", rayStyle == 0, QZ.violet) { rayStyle = 0 }
                        optChip("从顶", rayStyle == 1, QZ.violet) { rayStyle = 1 }
                        optChip("从底", rayStyle == 2, QZ.violet) { rayStyle = 2 }
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("血条位置").font(.system(size: 12, weight: .semibold)).foregroundColor(QZ.text)
                    HStack(spacing: 6) {
                        optChip("下方", hpPos == 0, QZ.cyan) { hpPos = 0 }
                        optChip("左侧", hpPos == 1, QZ.cyan) { hpPos = 1 }
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("文字位置").font(.system(size: 12, weight: .semibold)).foregroundColor(QZ.text)
                    HStack(spacing: 6) {
                        optChip("头顶", labelPos == 0, QZ.cyan) { labelPos = 0 }
                        optChip("脚下", labelPos == 1, QZ.cyan) { labelPos = 1 }
                    }
                }
                toggleRow("显示自己", "自己的框也画出来", isOn: $showSelf)
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("字号").font(.system(size: 12, weight: .semibold)).foregroundColor(QZ.text)
                        Spacer()
                        Text(String(format: "%.0f", textSize))
                            .font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundColor(QZ.cyan)
                    }
                    Slider(value: $textSize, in: 7...14, step: 1).accentColor(QZ.cyan)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("文字样式").font(.system(size: 12, weight: .semibold)).foregroundColor(QZ.text)
                    HStack(spacing: 6) {
                        optChip("一行", textMode == 0, QZ.cyan) { textMode = 0 }
                        optChip("两行", textMode == 1, QZ.cyan) { textMode = 1 }
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("文字颜色").font(.system(size: 12, weight: .semibold)).foregroundColor(QZ.text)
                    HStack(spacing: 6) {
                        optChip("主题", textColorIdx == 0, QZ.cyan) { textColorIdx = 0 }
                        optChip("白", textColorIdx == 1, .white) { textColorIdx = 1 }
                        optChip("黄", textColorIdx == 2, QZ.amber) { textColorIdx = 2 }
                        optChip("红", textColorIdx == 3, QZ.danger) { textColorIdx = 3 }
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("队伍样式").font(.system(size: 12, weight: .semibold)).foregroundColor(QZ.text)
                    HStack(spacing: 6) {
                        optChip("关", teamStyle == 0, QZ.violet) { teamStyle = 0 }
                        optChip("文字", teamStyle == 1, QZ.violet) { teamStyle = 1 }
                        optChip("色点", teamStyle == 2, QZ.violet) { teamStyle = 2 }
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("血条样式").font(.system(size: 12, weight: .semibold)).foregroundColor(QZ.text)
                    HStack(spacing: 6) {
                        optChip("普通", hpStyle == 0, QZ.cyan) { hpStyle = 0 }
                        optChip("分段", hpStyle == 1, QZ.cyan) { hpStyle = 1 }
                        optChip("数字", hpStyle == 2, QZ.cyan) { hpStyle = 2 }
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("血条粗细").font(.system(size: 12, weight: .semibold)).foregroundColor(QZ.text)
                        Spacer()
                        Text(String(format: "%.0f", hpThick))
                            .font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundColor(QZ.cyan)
                    }
                    Slider(value: $hpThick, in: 2...8, step: 1).accentColor(QZ.cyan)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("血条颜色").font(.system(size: 12, weight: .semibold)).foregroundColor(QZ.text)
                    HStack(spacing: 6) {
                        optChip("主题", hpColorIdx == 0, QZ.cyan) { hpColorIdx = 0 }
                        optChip("绿", hpColorIdx == 1, QZ.neon) { hpColorIdx = 1 }
                        optChip("红", hpColorIdx == 2, QZ.danger) { hpColorIdx = 2 }
                        optChip("白", hpColorIdx == 3, .white) { hpColorIdx = 3 }
                    }
                }
            }
        }
    }

    private func optChip(_ t: String, _ sel: Bool, _ tint: Color, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(qzT(t))
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(sel ? Color.black : QZ.dim)
                .frame(maxWidth: .infinity).padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(sel ? tint : Color.white.opacity(0.05))
                )
        }
        .buttonStyle(.plain)
    }

    private func distChip(_ t: String, _ v: Double) -> some View {
        Button { maxDist = v } label: {
            Text(qzT(t))
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(maxDist == v ? Color.black : QZ.dim)
                .frame(maxWidth: .infinity).padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(maxDist == v ? QZ.cyan : Color.white.opacity(0.05))
                )
        }
        .buttonStyle(.plain)
    }

    private var perfPanel: some View {
        QZPanel("性能模块", icon: "speedometer", tint: QZ.violet) {
            VStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("刷新率").font(.system(size: 13, weight: .semibold)).foregroundColor(QZ.text)
                        Spacer()
                        Text("\(Int(fps)) FPS")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(QZ.neon)
                    }
                    Slider(value: $fps, in: 1...120, step: 1).accentColor(QZ.neon)
                }
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("悬浮窗刷新").font(.system(size: 12, weight: .semibold)).foregroundColor(QZ.text)
                        Spacer()
                        Text("\(Int(ovHz)) Hz").font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundColor(QZ.violet)
                    }
                    HStack(spacing: 6) {
                        optChip("2", ovHz == 2, QZ.violet) { ovHz = 2 }
                        optChip("5", ovHz == 5, QZ.violet) { ovHz = 5 }
                        optChip("10", ovHz == 10, QZ.violet) { ovHz = 10 }
                        optChip("15", ovHz == 15, QZ.violet) { ovHz = 15 }
                        optChip("30", ovHz == 30, QZ.violet) { ovHz = 30 }
                    }
                }
                toggleRow("游戏内悬浮窗", "SpringBoard 顶层窗口", isOn: $overlayOn, tint: QZ.violet)
                toggleRow("没开游戏先待命", "", isOn: $autoWait)
                toggleRow("接上时通知", "", isOn: $notify)
            }
        }
    }

    private var stealthPanel: some View {
        QZPanel("防检模块", icon: "shield.lefthalf.filled", tint: QZ.amber) {
            VStack(spacing: 12) {
                toggleRow("隐藏进程名", "内核改名（mDNSResponder）", isOn: $hideProc, tint: QZ.amber)
                Text("打开后进程名在内核里被改掉，游戏和系统看不到真实名字。")
                    .font(.system(size: 10)).foregroundColor(QZ.faint)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var bgPanel: some View {
        QZPanel("后台模块", icon: "waveform", tint: QZ.cyan) {
            VStack(spacing: 12) {
                toggleRow("后台常驻（音频保活）", "切到游戏里照样扫，画面不中断", isOn: $keepAlive, tint: QZ.cyan)
            }
        }
    }

    private var sysPanel: some View {
        QZPanel("系统 · 支持", icon: "cpu", tint: QZ.neon) {
            VStack(spacing: 10) {
                sysRow("支持表", "\(QZSupportIndex.machineCount) 机型 / \(QZSupportIndex.comboCount) 个组合")
                sysRow("本机", QZSupportIndex.localSummary())
                sysRow("模型加载", "\(ds_krw_load_count()) 次")
                if !QZSupportIndex.isLocalSupported() || !lara_profile_ready() {
                    Text("这台机型在支持表里，但库里没现成偏移。点下面导入一个 profile 就能跑。")
                        .font(.system(size: 10)).foregroundColor(.orange)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                HStack(spacing: 8) {
                    smallButton("导入配置", QZ.neon) { showImport = true }
                    smallButton("诊断日志", QZ.cyan) {
                        UIPasteboard.general.string = eng.diagnosticsText()
                        sysMsg = "诊断日志已复制（贴给我）"
                    }
                    smallButton("沙盒通行证", QZ.amber) {
                        sysMsg = "沙盒扫描中…"
                        DispatchQueue.global(qos: .userInitiated).async {
                            let rc = qz_sbx_escape()
                            DispatchQueue.main.async {
                                sysMsg = rc == 0 ? "沙盒已通：可读 /var/mobile（看 [sbx] 日志）" : "沙盒失败 rc=\(rc)"
                            }
                        }
                    }
                }
                HStack(spacing: 8) {
                    smallButton("重扫偏移", QZ.neon) {
                        sysMsg = "扫描中…"
                        DispatchQueue.global(qos: .userInitiated).async {
                            let rc = eng.rescanOffsets()
                            DispatchQueue.main.async {
                                sysMsg = rc == 0 ? "偏移扫描完成（看 [upd] 日志）" : "扫描失败 rc=\(rc)"
                            }
                        }
                    }
                    smallButton("重试载体", QZ.violet) {
                        eng.retryCarrierNow { ok in sysMsg = ok ? "socket 载体起来了" : "还是没起来（看日志）" }
                    }
                    smallButton("安全断开", QZ.amber) {
                        eng.safeDisconnect()
                        sysMsg = "已断开：现在退出 App / 装新包都安全"
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("背景模板").font(.system(size: 12, weight: .semibold)).foregroundColor(QZ.text)
                    HStack(spacing: 6) {
                        optChip("系统", bgTheme == 0, QZ.cyan) { bgTheme = 0 }
                        optChip("深空", bgTheme == 1, QZ.cyan) { bgTheme = 1 }
                        optChip("液态玻璃", bgTheme == 2, QZ.cyan) { bgTheme = 2 }
                        optChip("照片", bgTheme == 3, QZ.cyan) { bgTheme = 3 }
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("语言").font(.system(size: 12, weight: .semibold)).foregroundColor(QZ.text)
                    HStack(spacing: 6) {
                        optChip("跟随系统", langMode == 0, QZ.cyan) { langMode = 0 }
                        optChip("中文", langMode == 1, QZ.cyan) { langMode = 1 }
                        optChip("English", langMode == 2, QZ.cyan) { langMode = 2 }
                    }
                }
                if !sysMsg.isEmpty {
                    Text(sysMsg).font(.system(size: 10)).foregroundColor(QZ.dim)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private func sysRow(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k).font(.system(size: 12)).foregroundColor(QZ.dim)
            Spacer()
            Text(v).font(.system(size: 11, weight: .semibold, design: .monospaced)).foregroundColor(QZ.text)
        }
    }

    private func smallButton(_ title: String, _ tint: Color, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(qzT(title))
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(tint)
                .frame(maxWidth: .infinity).padding(.vertical, 9)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(tint.opacity(0.12)))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(tint.opacity(0.45), lineWidth: 0.8))
        }
        .buttonStyle(.plain)
    }

    private var footer: some View {
        HStack {
            Text("Van-内核 · v\(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "") (\(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""))")
                .font(.system(size: 9, design: .monospaced)).foregroundColor(QZ.faint)
            Spacer()
            Text("SIGNED PROFILE 68/68").font(.system(size: 9, design: .monospaced)).foregroundColor(QZ.faint)
        }
        .padding(.top, 2)
    }

    // MARK: 导入偏移弹窗

    private var importSheet: some View {
        NavigationView {
            ZStack {
                QZBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 10) {
                            Image(systemName: "doc.badge.plus")
                                .font(.system(size: 22, weight: .bold)).foregroundColor(QZ.neon)
                            Text("缺少本机偏移配置")
                                .font(.system(size: 18, weight: .heavy)).foregroundColor(.white)
                        }
                        Text("本机：\(QZSupportIndex.localMachine()) · \(QZSupportIndex.localBuild())")
                            .font(.system(size: 12, design: .monospaced)).foregroundColor(QZ.dim)
                        Text("这台机型在支持表里，但库里还没有可用的偏移数据。把 profile 的 json 放进「文件 → 计算器 → 文档」，然后点下面自动导入。")
                            .font(.system(size: 12)).foregroundColor(QZ.text)
                            .fixedSize(horizontal: false, vertical: true)
                        Button {
                            profileMsg = eng.importLocalProfile()
                            if profileMsg.hasPrefix("导入成功") { showImport = false; eng.start() }
                        } label: {
                            Text("自动导入（Documents 里的 profile）")
                                .font(.system(size: 15, weight: .heavy))
                                .frame(maxWidth: .infinity).padding(.vertical, 14)
                        }
                        .buttonStyle(QZPrimaryButtonStyle(tint: QZ.neon))
                        if !profileMsg.isEmpty {
                            Text(profileMsg).font(.system(size: 11, design: .monospaced)).foregroundColor(QZ.dim)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Button("关掉这个窗口") { showImport = false }
                            .font(.system(size: 12, weight: .semibold)).foregroundColor(QZ.dim)
                            .frame(maxWidth: .infinity).padding(.top, 6)
                    }
                    .padding(18)
                }
            }
            .navigationTitle("Van-内核 · 导入")
            .navigationBarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(.dark)
    }
}


// MARK: - CC Pro 风格加载页（模仿 AX / CC Pro Loader 的界面）

struct QZLoaderView: View {
    @State private var page = 0
    @State private var showFunc = false
    @State private var showDriver = false
    @State private var showTutorial = false
    @AppStorage("qcDriver") private var driver = 0

    var body: some View {
        ZStack {
            QZBackground()
            ZStack {
                homePage.opacity(page == 0 ? 1 : 0).allowsHitTesting(page == 0)
                QZCheatView().opacity(page == 1 ? 1 : 0).allowsHitTesting(page == 1)
            }
            VStack { Spacer(); bottomBar }
        }
        .sheet(isPresented: $showFunc) { QZFuncSheet() }
        .sheet(isPresented: $showDriver) { QZDriverSheet() }
        .sheet(isPresented: $showTutorial) { QZTutorialSheet() }
    }

    // MARK: 首页

    private var homePage: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("加载程序").font(.system(size: 26, weight: .bold)).foregroundColor(.white)
                    Text("Van-内核 Loader").font(.system(size: 12)).foregroundColor(.white.opacity(0.55))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.white.opacity(0.10)))

                gameCard

                menuRow(icon: "slider.horizontal.3", c1: Color(red: 0.62, green: 0.20, blue: 0.28), c2: Color(red: 0.34, green: 0.10, blue: 0.16),
                        title: "功能设置", sub: "打开 Van-内核 参数设置") { showFunc = true }
                menuRow(icon: "car.fill", c1: Color(red: 0.60, green: 0.16, blue: 0.22), c2: Color(red: 0.30, green: 0.08, blue: 0.12),
                        title: "驱动刷入", sub: "连接驱动主程序与脚本，执行刷入或导出 KPM") { showDriver = true }
                menuRow(icon: "book.fill", c1: Color(red: 0.16, green: 0.34, blue: 0.70), c2: Color(red: 0.06, green: 0.16, blue: 0.44),
                        title: "使用教程", sub: "查看使用教程与操作指引") { showTutorial = true }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 100)
        }
    }

    private var gameCard: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(LinearGradient(colors: [Color(red: 0.95, green: 0.72, blue: 0.20), Color(red: 0.55, green: 0.25, blue: 0.10)],
                                         startPoint: .top, endPoint: .bottom))
                    .frame(width: 62, height: 62)
                Text("和").font(.system(size: 26, weight: .black)).foregroundColor(.white)
            }
            VStack(alignment: .leading, spacing: 5) {
                Text("和平精英").font(.system(size: 20, weight: .bold)).foregroundColor(.white)
                HStack(spacing: 12) {
                    HStack(spacing: 4) {
                        Circle().fill(Color.white.opacity(0.35)).frame(width: 6, height: 6)
                        Text("绘制已关闭").font(.system(size: 11)).foregroundColor(.white.opacity(0.45))
                    }
                    HStack(spacing: 4) {
                        Circle().fill(Color.red).frame(width: 6, height: 6)
                        Text("服务待命").font(.system(size: 11)).foregroundColor(.white.opacity(0.9))
                    }
                }
                HStack(spacing: 5) {
                    ForEach(["CETA", "ESP", "AIM", "KPM"], id: \.self) { t in
                        Text(t).font(.system(size: 9, weight: .bold))
                            .foregroundColor(Color(red: 1.0, green: 0.42, blue: 0.52))
                            .padding(.horizontal, 9).padding(.vertical, 3)
                            .background(Capsule().fill(Color(red: 0.42, green: 0.12, blue: 0.20).opacity(0.55)))
                    }
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundColor(.white.opacity(0.45))
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.white.opacity(0.10)))
        .onTapGesture { page = 1 }
    }

    private func menuRow(icon: String, c1: Color, c2: Color, title: String, sub: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 13) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(LinearGradient(colors: [c1, c2], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 46, height: 46)
                    Image(systemName: icon).font(.system(size: 18, weight: .semibold)).foregroundColor(.white)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.system(size: 17, weight: .semibold)).foregroundColor(.white)
                    Text(sub).font(.system(size: 11)).foregroundColor(.white.opacity(0.5))
                        .lineLimit(1).minimumScaleFactor(0.8)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundColor(.white.opacity(0.45))
            }
            .padding(13)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.white.opacity(0.09)))
        }
        .buttonStyle(.plain)
    }

    // MARK: 底部条（首页 / 设置）

    private var bottomBar: some View {
        HStack(spacing: 0) {
            tabBtn("首页", "square.grid.2x2.fill", 0)
            tabBtn("设置", "gearshape.fill", 1)
        }
        .padding(.horizontal, 6).padding(.vertical, 5)
        .background(Capsule().fill(Color.white.opacity(0.14)))
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
        .padding(.horizontal, 22)
        .padding(.bottom, 8)
    }

    private func tabBtn(_ t: String, _ ic: String, _ idx: Int) -> some View {
        Button { page = idx } label: {
            VStack(spacing: 2) {
                Image(systemName: ic).font(.system(size: 16, weight: .semibold))
                Text(t).font(.system(size: 10, weight: .semibold))
            }
            .foregroundColor(page == idx ? .white : .white.opacity(0.5))
            .frame(maxWidth: .infinity).padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(page == idx ? Color.white.opacity(0.18) : Color.clear))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 功能设置（模仿 CC Pro）

struct QZFuncSheet: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("qcPhysx") private var physx = true
    @AppStorage("qcFloatIcon") private var floatIcon = true
    @AppStorage("qcInfoStyle") private var infoStyle = 0

    var body: some View {
        ZStack {
            QZBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("功能设置").font(.system(size: 24, weight: .bold)).foregroundColor(.white)
                    Text("开关会保存，下次打开自动沿用").font(.system(size: 12)).foregroundColor(.white.opacity(0.5))

                    card {
                        QZToggleRow("Physx 模型掩体", note: "开启后使用物理射线判断掩体遮挡", isOn: $physx, tint: QZ.cyan)
                    }
                    card {
                        QZToggleRow("悬浮图标", note: "控制游戏内侧边悬浮入口显示", isOn: $floatIcon, tint: QZ.cyan)
                    }
                    card {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("信息样式").font(.system(size: 14, weight: .semibold)).foregroundColor(.white)
                                Spacer()
                                infoChip("经典", 0)
                                infoChip("简洁", 1)
                                infoChip("圆标", 2)
                            }
                            HStack(spacing: 8) {
                                stylePreview(0)
                                stylePreview(1)
                                stylePreview(2)
                            }
                        }
                    }
                    Button { dismiss() } label: {
                        Text("完成").font(.system(size: 16, weight: .semibold)).frame(maxWidth: .infinity).padding(.vertical, 13)
                    }
                    .buttonStyle(QZPrimaryButtonStyle(tint: QZ.cyan))
                }
                .padding(18)
            }
        }
        .preferredColorScheme(.dark)
    }

    private func card<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        c().padding(14).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.07)))
    }

    private func infoChip(_ t: String, _ v: Int) -> some View {
        Button { infoStyle = v } label: {
            Text(t).font(.system(size: 12, weight: .semibold))
                .foregroundColor(infoStyle == v ? .white : .white.opacity(0.55))
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(RoundedRectangle(cornerRadius: 8).fill(infoStyle == v ? QZ.cyan.opacity(0.55) : Color.white.opacity(0.08)))
        }.buttonStyle(.plain)
    }

    private func stylePreview(_ v: Int) -> some View {
        VStack(spacing: 4) {
            Text(v == 0 ? "3  Player" : (v == 1 ? "M416 [3]" : "M416"))
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundColor(v == 0 ? .white : QZ.neon)
            Text(v == 2 ? "③" : "Player").font(.system(size: 9)).foregroundColor(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity).frame(height: 54)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(infoStyle == v ? 0.16 : 0.05)))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(infoStyle == v ? QZ.cyan : Color.clear, lineWidth: 1.2))
        .onTapGesture { infoStyle = v }
    }
}

// MARK: - 驱动刷入 / 选择加载内核

struct QZDriverSheet: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("qcDriver") private var driver = 0

    var body: some View {
        ZStack {
            QZBackground()
            VStack(alignment: .leading, spacing: 16) {
                Text("选择加载内核").font(.system(size: 22, weight: .bold)).foregroundColor(.white)
                Text("请选择本次驱动刷入使用的内核模式").font(.system(size: 12)).foregroundColor(.white.opacity(0.5))
                HStack(spacing: 8) {
                    drvChip("独家驱动", 0)
                    drvChip("darksword", 1)
                    drvChip("vmread", 2)
                }
                Button { dismiss() } label: {
                    Text("确认选择").font(.system(size: 16, weight: .semibold)).frame(maxWidth: .infinity).padding(.vertical, 13)
                }
                .buttonStyle(QZPrimaryButtonStyle(tint: QZ.cyan))
                Spacer()
            }
            .padding(20)
        }
        .preferredColorScheme(.dark)
    }

    private func drvChip(_ t: String, _ v: Int) -> some View {
        Button { driver = v } label: {
            Text(t).font(.system(size: 13, weight: .semibold))
                .foregroundColor(driver == v ? .white : .white.opacity(0.6))
                .frame(maxWidth: .infinity).padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 10).fill(driver == v ? QZ.cyan.opacity(0.6) : Color.white.opacity(0.08)))
        }.buttonStyle(.plain)
    }
}

// MARK: - 使用教程

struct QZTutorialSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            QZBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("使用教程").font(.system(size: 24, weight: .bold)).foregroundColor(.white)
                    Text("Van-内核 使用步骤").font(.system(size: 12)).foregroundColor(.white.opacity(0.5))
                    Text("""
1. 点「和平精英」卡片进入设置页，确认内核就绪。

2. 点「功能设置」，按需要开关 物理掩体判断 / 悬浮图标，并选择信息样式。

3. 点「驱动刷入」，选择本次使用的内核模式（独家驱动 / darksword / vmread）。

4. 打开《和平精英》进入对局，会自动识别对局并开始绘制。

5. 需要再次进入设置时，点底部「设置」；里面包含绘制、性能、防检、后台、系统等全部选项。
""")
                    .font(.system(size: 13)).foregroundColor(.white.opacity(0.85))
                    .lineSpacing(6)
                    Button { dismiss() } label: {
                        Text("我知道了").font(.system(size: 16, weight: .semibold)).frame(maxWidth: .infinity).padding(.vertical, 13)
                    }
                    .buttonStyle(QZPrimaryButtonStyle(tint: QZ.cyan))
                }
                .padding(20)
            }
        }
        .preferredColorScheme(.dark)
    }
}

#endif
