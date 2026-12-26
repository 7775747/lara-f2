//
//  CreditsView.swift
//  lara-f2
//
//  Modern credits & acknowledgments page.
//

import SwiftUI

struct CreditsView: View {
    @Environment(\.openURL) private var openURL

    private struct Credit: Identifiable {
        let id = UUID()
        let name: String
        let role: String
        let initials: String
        let color: Color
        let url: String?
    }

    private let sections: [(title: String, icon: String, items: [Credit])] = [
        (
            "Our Fork",
            "hammer",
            [
                Credit(name: "Ping-2o / lara-f2",
                       role: "ANE F2 plane-ID exploit, libkrw socket carrier, RemoteCall synthetic worker, lifecycle fixes, signed auto-offsets profiles",
                       initials: "P2", color: .indigo,
                       url: "https://github.com/Ping-2o/lara-f2")
            ]
        ),
        (
            "Upstream & Tooling",
            "shippingbox",
            [
                Credit(name: "rooootdev / lara",
                       role: "Upstream lara toolbox, UI and feature set",
                       initials: "r", color: .purple,
                       url: "https://github.com/rooootdev/lara"),
                Credit(name: "Revealer-team / Terminus",
                       role: "Public krw_* API and profile tooling",
                       initials: "T", color: .teal, url: nil),
                Credit(name: "libkrw",
                       role: "Kernel read/write API conventions",
                       initials: "L", color: .blue, url: nil),
                Credit(name: "ios-offsets-db",
                       role: "Generated and Ed25519-signed offset profiles + Worker",
                       initials: "DB", color: .green,
                       url: "https://github.com/Ping-2o/ios-offsets-db")
            ]
        ),
        (
            "Research & Community",
            "person.3",
            [
                Credit(name: "wh1te4ever",
                       role: "Kernel exploit helper research",
                       initials: "w", color: .orange,
                       url: "https://github.com/wh1te4ever"),
                Credit(name: "Duy Tran",
                       role: "RemoteCall-related improvements and features",
                       initials: "DT", color: .cyan,
                       url: "https://github.com/khanhduytran0"),
                Credit(name: "AppInstalleriOS",
                       role: "Offsets research and kernel R/W help",
                       initials: "AI", color: .mint,
                       url: "https://github.com/AppInstalleriOSGH"),
                Credit(name: "jailbreak.party",
                       role: "dirtyZero tweaks",
                       initials: "JP", color: .pink,
                       url: "https://github.com/jailbreakdotparty"),
                Credit(name: "lunginspector",
                       role: "Frontend rewrite",
                       initials: "L", color: .yellow,
                       url: "https://github.com/lunginspector"),
                Credit(name: "Jurre",
                       role: "EditorView, PocketPoster helper and improvements",
                       initials: "J", color: .red,
                       url: "https://github.com/jurre111"),
                Credit(name: "neon",
                       role: "Respring script, zipmgr, passcode themes and App Decryption",
                       initials: "n", color: .purple,
                       url: "https://github.com/neonmodder123"),
                Credit(name: "Skadz",
                       role: "Respring method",
                       initials: "S", color: .blue,
                       url: "https://github.com/skadz108"),
                Credit(name: "hxhlb",
                       role: "Various bug fixes",
                       initials: "h", color: .teal,
                       url: "https://github.com/hxhlb"),
                Credit(name: "leminlimez",
                       role: "Various Cowabunga tweaks",
                       initials: "l", color: .green,
                       url: "https://github.com/leminlimez")
            ]
        ),
        (
            "Writeup Style",
            "doc.text",
            [
                Credit(name: "ClearSword",
                       role: "Style reference for exploitation documentation",
                       initials: "CS", color: .gray,
                       url: "https://github.com/TheRealClarity/ClearSword")
            ]
        )
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                ForEach(sections, id: \.title) { section in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            Image(systemName: section.icon)
                                .font(.caption.weight(.bold))
                            Text(section.title.uppercased())
                                .font(.caption.weight(.bold))
                                .tracking(0.6)
                        }
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 4)
                        VStack(spacing: 0) {
                            ForEach(Array(section.items.enumerated()), id: \.element.id) { index, item in
                                creditRow(item)
                                if index < section.items.count - 1 {
                                    Divider().padding(.leading, 46)
                                }
                            }
                        }
                        .padding(.horizontal, 14)
                        .background(Color(.secondarySystemGroupedBackground),
                                    in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Credits")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Built on the shoulders of great work", systemImage: "heart.fill")
                .font(.headline)
            Text("lara-f2 exists because of the upstream lara project, Terminus, libkrw and the iOS security research community. Thank you to everyone who shared tooling, offsets and research.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [Color.accentColor.opacity(0.18), Color.purple.opacity(0.12)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
    }

    private func creditRow(_ item: Credit) -> some View {
        Button {
            if let url = item.url, let u = URL(string: url) { openURL(u) }
        } label: {
            HStack(spacing: 12) {
                Text(item.initials)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(item.color.gradient, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(item.role)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                if item.url != nil {
                    Image(systemName: "arrow.up.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(.vertical, 11)
        }
        .buttonStyle(.plain)
    }
}
