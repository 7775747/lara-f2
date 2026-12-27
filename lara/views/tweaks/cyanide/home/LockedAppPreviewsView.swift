//
//  LockedAppPreviewsView.swift
//  lara-f2 — Cyanide Home/SpringBoard port (AGPL-3.0, kolbicz/Cyanide)
//

import SwiftUI

struct LockedAppPreviewsView: View {
    @ObservedObject var mgr: laramgr
    @State private var running = false
    @State private var status = ""

    var body: some View {
        List {
            Section(header: HeaderLabel(text: "Locked App Previews", icon: "lock.open.display"),
                    footer: Text("Notification previews for apps locked with Require Face ID. Makes BulletinBoard's BBAppProtectionMonitor answer NO for isApplicationLocked: and re-evaluates locked sections so normal preview settings apply again. Opening the app still asks for Face ID. Stop locks the previews again.")) {
                CyanideHomeRunButton(title: "Show Locked App Previews", systemImage: "eye",
                                     disabled: !mgr.rcready, running: running) {
                    apply()
                }
                CyanideHomeRunButton(title: "Stop (Lock Previews Again)", systemImage: "lock",
                                     disabled: !mgr.rcready, running: running) {
                    stop()
                }
            }
            CyanideHomeStatusBanner(text: status)
        }
        .navigationTitle("Locked App Previews")
        .onAppear { CyanideHomeRuntime.bootstrap() }
    }

    private func apply() {
        running = true
        status = L("Restoring locked app previews…")
        CyanideHomeRuntime.runSpringBoard(mgr, name: "Locked App Previews") {
            ch_lockedpreviews_apply()
        } completion: { ok in
            running = false
            status = ok ? L("Locked app previews restored.")
                        : L("Could not apply Locked App Previews. Check the log.")
        }
    }

    private func stop() {
        running = true
        status = L("Locking app previews again…")
        CyanideHomeRuntime.runSpringBoard(mgr, name: "Stop Locked App Previews") {
            ch_lockedpreviews_stop()
        } completion: { ok in
            running = false
            status = ok ? L("Locked app previews hidden again.")
                        : L("Stop did not complete. Respring to restore the default.")
        }
    }
}
