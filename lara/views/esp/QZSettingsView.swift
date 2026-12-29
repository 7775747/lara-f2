//
//  QZSettingsView.swift
//  轻舟视界 · 设置页
//

import SwiftUI

struct QZSettingsView: View {
    @ObservedObject private var cfg = ESPConfig.shared
    @AppStorage("appLanguage") private var appLanguage: String = "zh-Hans"
    @State private var langIndex: Int = 0
    @State private var resetDone = false

    private var accent: Color { QZ.accent(cfg.theme) }

    private var appVersion: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "2.0"
    }

    var body: some View {
        ZStack {
            QZBackground(tint: QZ.violet)
            ScrollView {
                VStack(spacing: 14) {
                    header
                    aboutPanel
                    languagePanel
                    resetPanel
                    creditPanel
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 30)
            }
        }
        .onAppear {
            langIndex = appLanguage == "zh-Hant" ? 1 : 0
        }
    }

    private var header: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 2) {
                Text("设置")
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                Text("版本信息 · 语言 · 配置复位")
                    .font(.system(size: 11))
                    .foregroundColor(QZ.dim)
            }
            Spacer()
        }
        .padding(.top, 4)
    }

    private var aboutPanel: some View {
        QZPanel("关于", icon: "info.circle") {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(
                            LinearGradient(colors: [QZ.neon.opacity(0.35), QZ.cyan.opacity(0.25)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .frame(width: 58, height: 58)
                    Text("轻")
                        .font(.system(size: 26, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text("轻舟视界")
                        .font(.system(size: 18, weight: .heavy, design: .rounded))
                        .foregroundColor(QZ.text)
                    Text("版本 \(appVersion)")
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(QZ.dim)
                    Text("和平精英 · 内核绘制工具")
                        .font(.system(size: 11))
                        .foregroundColor(QZ.faint)
                }
                Spacer()
            }
        }
    }

    private var languagePanel: some View {
        QZPanel("语言", icon: "globe") {
            QZSegmented(options: ["中文", "粤语"], index: $langIndex, tint: accent)
                .onChange(of: langIndex) { idx in
                    appLanguage = idx == 1 ? "zh-Hant" : "zh-Hans"
                    AppLanguage.apply(appLanguage)
                }
            Text("切换后重启本界生效。")
                .font(.system(size: 10))
                .foregroundColor(QZ.faint)
        }
    }

    private var resetPanel: some View {
        QZPanel("配置", icon: "arrow.counterclockwise") {
            Button {
                resetConfig()
            } label: {
                Text(resetDone ? "已恢复默认" : "恢复默认绘制 / 自瞄参数")
            }
            .buttonStyle(QZGhostButtonStyle(tint: QZ.amber))
            Text("只还原本界里的开关和滑条，不动内核状态。")
                .font(.system(size: 10))
                .foregroundColor(QZ.faint)
        }
    }

    private var creditPanel: some View {
        QZPanel("制作") {
            VStack(alignment: .leading, spacing: 6) {
                Text("轻舟制作QQ3897925219")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(QZ.text)
                Text("内核读写来自 Terminus（GPL-3.0）；本界仅保留驱动、绘制参数、自瞄参数三块。")
                    .font(.system(size: 10))
                    .foregroundColor(QZ.faint)
            }
        }
    }

    private func resetConfig() {
        cfg.enabled = false
        cfg.box = true
        cfg.filled = false
        cfg.skeleton = true
        cfg.health = true
        cfg.distance = true
        cfg.name = true
        cfg.team = false
        cfg.line = true
        cfg.knocked = true
        cfg.vehicle = false
        cfg.loot = false
        cfg.maxDist = 200
        cfg.lineWidth = 1.5
        cfg.opacity = 0.9
        cfg.theme = 0
        cfg.aimEnabled = false
        cfg.aimTouch = false
        cfg.aimFire = false
        cfg.aimRecoil = false
        cfg.aimSkipBot = true
        cfg.aimBone = 0
        cfg.aimRange = 120
        cfg.aimSpeed = 8
        resetDone = true
    }
}
