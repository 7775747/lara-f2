//
//  KernelHomeView.swift
//  Van-内核 v1.0.3 —— 首页 = 刷入内核页
//

import SwiftUI

struct KernelHomeView: View {
    @StateObject private var model = VKKernelModel()

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 12) {
                header
                deviceCard
                mainButton
                checkCard
                historyCard
            }
            .padding(16)
        }
        .background(Color(red: 0.055, green: 0.06, blue: 0.09).ignoresSafeArea())
        .preferredColorScheme(.dark)
        .onAppear { model.bootstrap(); model.refreshOffsets() }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Van-内核").font(.system(size: 26, weight: .heavy)).foregroundColor(.white)
            Text("v1.0.3").font(.system(size: 13, weight: .semibold)).foregroundColor(.gray)
            Spacer()
            Button("清除跳过记录") {
                model.clearSkips()
                model.tip = "已清除跳过记录，可重新尝试开启内核"
            }
            .font(.system(size: 11))
            .foregroundColor(.gray)
        }
    }

    private var deviceCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("机型 / 系统").font(.system(size: 12, weight: .bold)).foregroundColor(.white)
                Spacer()
                Text(model.deviceLine).font(.system(size: 12, design: .monospaced)).foregroundColor(.gray)
            }
            HStack(alignment: .top, spacing: 6) {
                Text(model.tableOK ? "✅" : "❌").font(.system(size: 13))
                Text(model.tableLine)
                    .font(.system(size: 11))
                    .foregroundColor(model.tableOK ? .green.opacity(0.85) : .red.opacity(0.9))
            }
            HStack(alignment: .top, spacing: 6) {
                Text(model.offsetsOK ? "✅" : "❌").font(.system(size: 13))
                Text(model.offsetsLine)
                    .font(.system(size: 11))
                    .foregroundColor(model.offsetsOK ? .green.opacity(0.85) : .red.opacity(0.9))
            }
            HStack(alignment: .top, spacing: 6) {
                Text(model.rcOK ? "✅" : "❌").font(.system(size: 13))
                Text(model.rcLine)
                    .font(.system(size: 11))
                    .foregroundColor(model.rcOK ? .green.opacity(0.85) : .red.opacity(0.9))
            }
            if !model.cacheLine.isEmpty {
                HStack(alignment: .top, spacing: 6) {
                    Text("🗂").font(.system(size: 11))
                    Text(model.cacheLine).font(.system(size: 10)).foregroundColor(.gray)
                }
            }
            if !model.autoLine.isEmpty {
                HStack(alignment: .top, spacing: 6) {
                    Text(model.autoLine.hasPrefix("自动偏移 ✅") ? "🧮" : "⚠️").font(.system(size: 11))
                    Text(model.autoLine).font(.system(size: 9, design: .monospaced)).foregroundColor(.gray)
                }
            }
            if !model.remoteLine.isEmpty {
                HStack(alignment: .top, spacing: 6) {
                    Text("🔄").font(.system(size: 11))
                    Text(model.remoteLine).font(.system(size: 10)).foregroundColor(.gray)
                }
            }
            HStack(spacing: 8) {
                Button(model.refreshing ? "联网更新中…" : "联网更新偏移表") { model.refreshOffsets() }
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Color.white.opacity(0.10))
                    .cornerRadius(8)
                    .disabled(model.refreshing)
                Spacer()
            }
            HStack(alignment: .top, spacing: 6) {
                Text(model.ready ? "✅" : "❓").font(.system(size: 13))
                Text(model.ready ? "内核已开启" : "内核未开启")
                    .font(.system(size: 11)).foregroundColor(.gray)
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.05))
        .cornerRadius(12)
    }

    private var mainButton: some View {
        VStack(spacing: 6) {
            Button { model.startKernel() } label: {
                HStack(spacing: 8) {
                    Image(systemName: model.ready ? "checkmark.shield.fill" : "bolt.fill")
                    Text(model.injecting ? "开启内核中…" : (model.ready ? "内核已开启 ✓" : "开启内核"))
                        .font(.system(size: 19, weight: .heavy))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(model.ready ? Color.green.opacity(0.55) :
                              (model.tableOK ? Color.accentColor.opacity(model.injecting ? 0.4 : 0.85)
                                             : Color.gray.opacity(0.35)))
                )
            }
            .buttonStyle(.plain)
            .disabled(model.injecting || !model.tableOK)

            Text(model.tip)
                .font(.system(size: 11))
                .foregroundColor(.orange)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
    }

    private var checkCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("内核自检（4 项全绿才算成功）").font(.system(size: 12, weight: .bold)).foregroundColor(.white)
            if model.checks.isEmpty {
                Text("开启内核后自动跑：kread 魔数 / kwrite 写回 / KASLR / socket 载体")
                    .font(.system(size: 11)).foregroundColor(.gray)
            } else {
                ForEach(model.checks) { c in
                    HStack(alignment: .top, spacing: 6) {
                        Text(c.ok ? "✅" : "❌").font(.system(size: 13))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(c.title).font(.system(size: 12, weight: .semibold)).foregroundColor(.white)
                            Text(c.detail).font(.system(size: 10, design: .monospaced)).foregroundColor(.gray)
                        }
                        Spacer()
                    }
                }
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.05))
        .cornerRadius(12)
    }

    private var historyCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("上次失败记录").font(.system(size: 11, weight: .bold)).foregroundColor(.gray)
            if model.history.isEmpty {
                Text("无").font(.system(size: 10)).foregroundColor(.gray.opacity(0.6))
            } else {
                ForEach(Array(model.history.suffix(4)), id: \.self) { h in
                    Text(h).font(.system(size: 9)).foregroundColor(.gray)
                }
            }
        }
        .padding(10)
        .background(Color.white.opacity(0.04))
        .cornerRadius(10)
    }
}
