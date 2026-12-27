//
//  AppSwitcherGridView.swift
//  lara — Experimental: grid App Switcher.
//  Logic ported from Cyanide (AGPL-3.0).
//

import SwiftUI

struct AppSwitcherGridView: View {
    @ObservedObject var mgr: laramgr
    @State private var status = ""
    @State private var working = false

    var body: some View {
        List {
            Section(header: HeaderLabel(text: L("Actions"), icon: "square.grid.2x2")) {
                Button {
                    run(L("Apply")) { cy_appswitchergrid_apply($0) }
                } label: {
                    Label(L("Enable Grid App Switcher"), systemImage: "play.fill")
                }
                .disabled(working || !mgr.rcready)
                Button(role: .destructive) {
                    run(L("Restore")) { cy_appswitchergrid_stop($0) }
                } label: {
                    Label(L("Restore Stock Switcher"), systemImage: "arrow.counterclockwise")
                }
                .disabled(working || !mgr.rcready)
                Button {
                    cy_appswitchergrid_forget()
                    status = L("Forgot saved state.")
                } label: {
                    Label(L("Forget Saved State"), systemImage: "xmark.circle")
                }
                if !status.isEmpty {
                    Text(status).font(.caption).foregroundColor(.secondary)
                }
            }
            Section(footer: Text(L("In memory for the current SpringBoard session; a respring restores stock."))) { EmptyView() }
            CyanideStatusLogBox()
        }
        .navigationTitle("App Switcher Grid")
        .onAppear { cySyncVarRW(mgr) }
    }

    private func run(_ label: String, _ work: @escaping (UnsafeMutableRawPointer) -> Bool) {
        guard let proc = cyProcPtr(mgr) else { status = L("RemoteCall on SpringBoard is not ready."); return }
        working = true
        status = L("Working…")
        DispatchQueue.global(qos: .userInitiated).async {
            let ok = work(proc)
            DispatchQueue.main.async {
                working = false
                status = ok ? LF("%@ succeeded.", label) : LF("%@ failed. Check the log.", label)
                mgr.logmsg("[AppSwitcherGrid] \(label) ok=\(ok)")
            }
        }
    }
}
