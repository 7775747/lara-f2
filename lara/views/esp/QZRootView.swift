//
//  QZRootView.swift
//  轻舟视界 · 底部四个页面
//

import SwiftUI

struct QZRootView: View {
    @EnvironmentObject private var mgr: laramgr
    @State private var tab: Int = 0

    var body: some View {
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
    }
}
