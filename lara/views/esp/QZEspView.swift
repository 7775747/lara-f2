//
//  QZEspView.swift
//  轻舟视界 · 绘制页
//

import SwiftUI

struct QZEspView: View {
    @ObservedObject private var cfg = ESPConfig.shared
    @EnvironmentObject private var mgr: laramgr

    private var accent: Color { QZ.accent(cfg.theme) }

    var body: some View {
        ZStack {
            QZBackground(tint: accent)
            ScrollView {
                VStack(spacing: 14) {
                    header
                    masterPanel
                    elementPanel
                    rangePanel
                    lookPanel
                    extrasPanel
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
                Text("绘制")
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                Text("人物透视 · 方框 / 骨骼 / 血条 / 射线")
                    .font(.system(size: 11))
                    .foregroundColor(QZ.dim)
            }
            Spacer()
            QZTag(text: mgr.dsready ? "驱动已就绪" : "驱动未启动", color: mgr.dsready ? accent : QZ.faint)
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
                    Image(systemName: "viewfinder")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(accent)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("人物透视")
                        .font(.system(size: 18, weight: .heavy, design: .rounded))
                        .foregroundColor(QZ.text)
                    Text("总开关，关掉后下面所有绘制项都不生效")
                        .font(.system(size: 11))
                        .foregroundColor(QZ.dim)
                }
                Spacer(minLength: 6)
                Toggle("", isOn: $cfg.enabled)
                    .labelsHidden()
                    .toggleStyle(QZSwitch(tint: accent))
            }
            HStack(spacing: 8) {
                QZDot(color: cfg.enabled ? accent : QZ.faint, size: 6)
                Text(cfg.enabled ? "已开启 · 参数自动保存" : "已关闭 · 参数自动保存")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(cfg.enabled ? accent : QZ.dim)
                Spacer()
            }
        }
    }

    private var elementPanel: some View {
        QZPanel("绘制元素", icon: "square.stack.3d.up") {
            QZToggleRow("方框", note: "目标外面套一个矩形框，最直观。", isOn: $cfg.box, tint: accent)
            divider
            QZToggleRow("方框填色", note: "把方框内部也淡淡填上颜色。", isOn: $cfg.filled, tint: accent)
            divider
            QZToggleRow("骨骼", note: "画出人物骨架线，能看清姿势。", isOn: $cfg.skeleton, tint: accent)
            divider
            QZToggleRow("血条", note: "在方框左侧画一条血量柱。", isOn: $cfg.health, tint: accent)
            divider
            QZToggleRow("距离", note: "显示目标离你多远，单位米。", isOn: $cfg.distance, tint: accent)
            divider
            QZToggleRow("名字", note: "在框上方显示玩家名字。", isOn: $cfg.name, tint: accent)
            divider
            QZToggleRow("队伍", note: "显示队伍编号，方便分辨敌我。", isOn: $cfg.team, tint: accent)
            divider
            QZToggleRow("射线", note: "从屏幕顶部中间拉一条线到目标。", isOn: $cfg.line, tint: accent)
            divider
            QZToggleRow("倒地", note: "已倒地的人也算进去画出来。", isOn: $cfg.knocked, tint: accent)
        }
    }

    private var rangePanel: some View {
        QZPanel("距离范围", icon: "ruler") {
            QZSliderRow(
                title: "绘制距离上限",
                value: $cfg.maxDist,
                range: 50...400,
                step: 10,
                tint: accent,
                display: { "\(Int($0)) m" }
            )
            Text("超出的目标直接不画，画面更干净，行为上也更低调。")
                .font(.system(size: 10))
                .foregroundColor(QZ.faint)
        }
    }

    private var lookPanel: some View {
        QZPanel("外观", icon: "paintbrush") {
            QZSliderRow(
                title: "线条粗细",
                value: $cfg.lineWidth,
                range: 1...4,
                step: 0.5,
                tint: accent,
                display: { String(format: "%.1f", $0) }
            )
            QZSliderRow(
                title: "不透明度",
                value: $cfg.opacity,
                range: 0.2...1.0,
                step: 0.05,
                tint: accent,
                display: { "\(Int($0 * 100))%" }
            )
            Text("配色")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(QZ.dim)
            QZSegmented(options: QZ.themeNames, index: $cfg.theme, tint: accent)
        }
    }

    private var extrasPanel: some View {
        QZPanel("其它目标", icon: "car") {
            QZToggleRow("车辆", note: "载具也画一个框。", isOn: $cfg.vehicle, tint: accent)
            divider
            QZToggleRow("物资", note: "地面物资、空投另画小标记。", isOn: $cfg.loot, tint: accent)
        }
    }

    private var divider: some View {
        Divider().overlay(Color.white.opacity(0.06))
    }
}
