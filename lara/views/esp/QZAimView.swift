//
//  QZAimView.swift
//  轻舟视界 · 自瞄页
//

import SwiftUI

struct QZAimView: View {
    @ObservedObject private var cfg = ESPConfig.shared
    @EnvironmentObject private var mgr: laramgr

    private var accent: Color { QZ.accent(cfg.theme) }

    var body: some View {
        ZStack {
            QZBackground(tint: QZ.amber)
            ScrollView {
                VStack(spacing: 14) {
                    header
                    masterPanel
                    optionPanel
                    bonePanel
                    tunePanel
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 30)
            }
        }
    }

    private var header: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 2) {
                Text("自瞄")
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                Text("辅助瞄准 · 触摸吸人 / 自动开火 / 压枪")
                    .font(.system(size: 11))
                    .foregroundColor(QZ.dim)
            }
            Spacer()
            QZTag(text: mgr.dsrunning ? "驱动注入中" : (mgr.dsready ? "驱动已就绪" : "驱动未启动"),
                  color: mgr.dsready ? accent : QZ.faint)
        }
        .padding(.top, 4)
    }

    private var masterPanel: some View {
        QZPanel {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(accent.opacity(0.15))
                        .frame(width: 46, height: 46)
                    Image(systemName: "scope")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(accent)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("辅助瞄准")
                        .font(.system(size: 18, weight: .heavy, design: .rounded))
                        .foregroundColor(QZ.text)
                    Text("总开关，关掉后下面的自瞄项全部不生效")
                        .font(.system(size: 11))
                        .foregroundColor(QZ.dim)
                }
                Spacer(minLength: 6)
                Toggle("", isOn: $cfg.aimEnabled)
                    .labelsHidden()
                    .toggleStyle(QZSwitch(tint: accent))
            }
        }
    }

    private var optionPanel: some View {
        QZPanel("触发方式", icon: "hand.tap") {
            QZToggleRow("触摸自瞄", note: "手指按住屏幕开镜时，准心朝目标靠。", isOn: $cfg.aimTouch, tint: accent)
            Divider().overlay(Color.white.opacity(0.06))
            QZToggleRow("自动开火", note: "准心压到目标身上就自动开火。", isOn: $cfg.aimFire, tint: accent)
            Divider().overlay(Color.white.opacity(0.06))
            QZToggleRow("压枪修正", note: "开火时自动往下拉，抵消后坐力。", isOn: $cfg.aimRecoil, tint: accent)
            Divider().overlay(Color.white.opacity(0.06))
            QZToggleRow("屏蔽人机", note: "AI 人机不参与自瞄，留着更好打真人。", isOn: $cfg.aimSkipBot, tint: accent)
        }
    }

    private var bonePanel: some View {
        QZPanel("锁定部位", icon: "figure.stand") {
            QZSegmented(options: ["头部", "胸部", "腹部"], index: $cfg.aimBone, tint: accent)
            Text("头部命中率高、最容易露；胸部更稳、看起来更像正常对枪。")
                .font(.system(size: 10))
                .foregroundColor(QZ.faint)
        }
    }

    private var tunePanel: some View {
        QZPanel("参数", icon: "dial.min") {
            QZSliderRow(
                title: "生效距离",
                value: $cfg.aimRange,
                range: 20...300,
                step: 10,
                tint: accent,
                display: { "\(Int($0)) m" }
            )
            QZSliderRow(
                title: "跟随速度",
                value: $cfg.aimSpeed,
                range: 1...20,
                step: 1,
                tint: accent,
                display: { "\(Int($0))" }
            )
            Text("速度越小越自然，拉满会像机械臂。")
                .font(.system(size: 10))
                .foregroundColor(QZ.faint)
        }
    }
}
