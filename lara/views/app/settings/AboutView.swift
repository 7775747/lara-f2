//
//  AboutView.swift
//  lara-f2
//
//  Modern About / status / exploit summary / links / credits page.
//

import SwiftUI
import UIKit

struct AboutView: View {
    @EnvironmentObject var mgr: laramgr
    @Environment(\.openURL) private var openURL

    private var targetLine: String {
        "\(devicemachine()) · iOS \(UIDevice.current.systemVersion)"
    }

    private var slideLine: String {
        if mgr.kernslide != 0 {
            return String(format: "0x%llx", mgr.kernslide)
        }
        return "Not resolved"
    }

    private var profileLine: String {
        let m = String(cString: lara_profile_selected_machine())
        let b = String(cString: lara_profile_selected_build())
        let s = String(cString: lara_profile_selected_source())
        if m.isEmpty || b.isEmpty {
            return "Not loaded"
        }
        return "\(m) / \(b) · \(s)"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                heroCard
                runtimeCard
                exploitCard
                linksCard
                creditsCard
                disclaimerCard
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Hero

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                Image(uiImage: AppInfo.appIcon ?? UIImage())
                    .resizable()
                    .scaledToFit()
                    .frame(width: 68, height: 68)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color.white.opacity(0.25), lineWidth: 1)
                    }
                    .shadow(color: .black.opacity(0.25), radius: 10, y: 5)
                VStack(alignment: .leading, spacing: 3) {
                    Text("lara-f2")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Version \(AppInfo.appVersion) (\(AppInfo.appBuild))")
                        .font(.system(size: 13, weight: .regular, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.85))
                    Text("ANE F2 plane-ID kernel R/W")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white.opacity(0.9))
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 8) {
                heroBadge("iPhone17,5", icon: "iphone")
                heroBadge("iOS 27.0 RC 24A435", icon: "lock.shield")
                heroBadge("Data-only", icon: "memorychip")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.08, green: 0.10, blue: 0.24),
                    Color(red: 0.23, green: 0.14, blue: 0.42),
                    Color(red: 0.10, green: 0.33, blue: 0.52)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.18), radius: 16, y: 8)
    }

    private func heroBadge(_ text: String, icon: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption2.weight(.semibold))
            Text(text)
                .font(.caption2.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(Color.white.opacity(0.14), in: Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 1))
    }

    // MARK: - Runtime status

    private var runtimeCard: some View {
        card(title: "Device & Runtime", icon: "waveform.path.ecg") {
            VStack(spacing: 0) {
                statusRow(icon: "iphone", title: "Target", value: targetLine, tint: .blue)
                divider
                statusRow(icon: "number", title: "Kernel slide", value: slideLine, tint: .purple)
                divider
                statusRow(icon: "doc.badge.gearshape", title: "Offsets profile", value: profileLine, tint: .teal)
                divider
                statusRow(icon: "point.3.connected.trianglepath.dotted",
                          title: "Terminus carrier",
                          value: mgr.dsready ? "Socket carrier active" : "Idle",
                          tint: mgr.dsready ? .green : .secondary)
                divider
                statusRow(icon: "bolt.horizontal.circle",
                          title: "RemoteCall",
                          value: mgr.rcready ? "SpringBoard ready" : "Idle",
                          tint: mgr.rcready ? .green : .secondary)
                divider
                statusRow(icon: "externaldrive.badge.checkmark",
                          title: "Post-exploit",
                          value: postExploitLine,
                          tint: (mgr.vfsready || mgr.sbxready) ? .green : .secondary)
            }
        }
    }

    private var postExploitLine: String {
        switch (mgr.vfsready, mgr.sbxready) {
        case (true, true): return "VFS + SBX ready"
        case (true, false): return "VFS ready"
        case (false, true): return "SBX ready"
        default: return "Idle"
        }
    }

    // MARK: - Exploit summary

    private var exploitCard: some View {
        card(title: "Exploit Stack", icon: "ant") {
            VStack(spacing: 12) {
                featureRow(icon: "cpu", color: .indigo,
                           title: "ANE F2 plane-ID",
                           detail: "Data-only 64-bit kernel read/write through AppleH16ANEInterface opcode 0x581.")
                featureRow(icon: "point.3.connected.trianglepath.dotted", color: .teal,
                           title: "Terminus stable socket carrier",
                           detail: "PTOV-backed carrier with KASLR slide cache, queue restore and synchronous teardown.")
                featureRow(icon: "bolt.horizontal.circle", color: .orange,
                           title: "RemoteCall",
                           detail: "Cyanide synthetic worker thread for SpringBoard with TRO swap and JOP-disable exception replies.")
                featureRow(icon: "checkmark.shield", color: .green,
                           title: "Signed offsets profiles",
                           detail: "Ed25519-signed profiles from ios-offsets-db, cached via lara-f2.pages.dev.")
            }
        }
    }

    // MARK: - Links

    private var linksCard: some View {
        card(title: "Links", icon: "link") {
            VStack(spacing: 0) {
                linkRow(icon: "chevron.left.forwardslash.chevron.right", color: .primary,
                        title: "GitHub — Ping-2o/lara-f2",
                        subtitle: "Source, releases and documentation",
                        url: "https://github.com/Ping-2o/lara-f2")
                divider
                linkRow(icon: "cloud", color: .blue,
                        title: "lara-f2.pages.dev",
                        subtitle: "Signed profile Worker / index",
                        url: "https://lara-f2.pages.dev")
                divider
                linkRow(icon: "cylinder.split.1x2", color: .teal,
                        title: "ios-offsets-db",
                        subtitle: "Generated & signed offset profiles",
                        url: "https://github.com/Ping-2o/ios-offsets-db")
                divider
                linkRow(icon: "arrow.triangle.branch", color: .purple,
                        title: "Upstream lara",
                        subtitle: "rooootdev/lara toolbox",
                        url: "https://github.com/rooootdev/lara")
            }
        }
    }

    // MARK: - Credits summary

    private var creditsCard: some View {
        card(title: "Credits", icon: "heart.text.square") {
            VStack(spacing: 0) {
                creditRow(name: "Ping-2o / lara-f2",
                          role: "ANE F2 exploit, libkrw carrier, RemoteCall, lifecycle, signed profiles",
                          initials: "P2", color: .indigo)
                divider
                creditRow(name: "rooootdev / lara",
                          role: "Upstream lara toolbox and UI",
                          initials: "r", color: .purple)
                divider
                creditRow(name: "Revealer-team / Terminus",
                          role: "krw_* API and profile tooling",
                          initials: "T", color: .teal)
                divider
                creditRow(name: "libkrw",
                          role: "Kernel R/W API conventions",
                          initials: "L", color: .blue)
                divider
                creditRow(name: "ios-offsets-db",
                          role: "Signed offset profiles and Worker",
                          initials: "DB", color: .green)
                divider
                NavigationLink(destination: CreditsView()) {
                    HStack {
                        Image(systemName: "person.2")
                            .foregroundStyle(.secondary)
                        Text("All credits & contributors")
                            .font(.subheadline.weight(.medium))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.vertical, 10)
                }
                .foregroundStyle(.primary)
            }
        }
    }

    private var disclaimerCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Authorized research only", systemImage: "exclamationmark.triangle")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
            Text("AI-generated security research for the project owner's device and Apple's publicly shipped firmware. Data-only kernel R/W; no RO/SPTM writes, no kcall, no persistence. Kernel R/W tooling can panic or corrupt a device — use only on hardware you own.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // MARK: - Building blocks

    private var divider: some View {
        Divider().padding(.leading, 34)
    }

    private func card<Content: View>(title: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                Text(title.uppercased())
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .tracking(0.6)
            }
            .padding(.horizontal, 4)
            VStack(alignment: .leading, spacing: 0) {
                content()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 4)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    private func statusRow(icon: String, title: String, value: String, tint: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 22)
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.primary)
            Spacer(minLength: 8)
            Text(value)
                .font(.system(size: 12, weight: .regular, design: .monospaced))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
        }
        .padding(.vertical, 10)
    }

    private func featureRow(icon: String, color: Color, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 30, height: 30)
                .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }

    private func linkRow(icon: String, color: Color, title: String, subtitle: String, url: String) -> some View {
        Button {
            if let u = URL(string: url) { openURL(u) }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(color)
                    .frame(width: 22)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.vertical, 10)
        }
        .buttonStyle(.plain)
    }

    private func creditRow(name: String, role: String, initials: String, color: Color) -> some View {
        HStack(spacing: 12) {
            Text(initials)
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(color.gradient, in: Circle())
            VStack(alignment: .leading, spacing: 1) {
                Text(name)
                    .font(.subheadline.weight(.semibold))
                Text(role)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 10)
    }
}

struct AboutSummaryCell: View {
    var body: some View {
        HStack(spacing: 14) {
            Image(uiImage: AppInfo.appIcon ?? UIImage())
                .resizable()
                .scaledToFit()
                .frame(width: 58, height: 58)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color.primary.opacity(0.12), lineWidth: 1)
                }
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text("lara-f2")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                    Text("v\(AppInfo.appVersion)")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.accentColor.gradient, in: Capsule())
                }
                Text("ANE F2 plane-ID · Terminus carrier · RemoteCall")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text("iPhone17,5 · iOS 27.0 RC 24A435")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 2)
    }
}
