//
//  AxonLiteView.swift
//  lara — Experimental: Axon Lite notification grouping overlay.
//  Logic ported from Cyanide's axonlite (AGPL-3.0).
//

import SwiftUI

struct AxonLiteView: View {
    @ObservedObject var mgr: laramgr
    @State private var status = ""
    @State private var working = false

    var body: some View {
        List {
            Section(header: HeaderLabel(text: L("Status"), icon: "bell.badge.waveform")) {
                HStack {
                    Text(L("Initial cache"))
                    Spacer()
                    Text(L(cy_axonlite_cache_ready() ? "Ready" : "Not ready")).foregroundColor(.secondary)
                }
                if !status.isEmpty {
                    Text(status).font(.caption).foregroundColor(.secondary)
                }
            }
            Section(header: HeaderLabel(text: L("Actions"), icon: "wrench.and.screwdriver")) {
                Button {
                    run(L("Apply")) { cy_axonlite_apply($0) }
                } label: {
                    Label(L("Apply Axon Lite"), systemImage: "play.fill")
                }
                .disabled(working || !mgr.rcready)
                Button {
                    run(L("Reset Selection")) { cy_axonlite_reset_selection($0) }
                } label: {
                    Label(L("Reset Grouping Selection"), systemImage: "arrow.counterclockwise")
                }
                .disabled(working || !mgr.rcready)
                Button(role: .destructive) {
                    run(L("Stop")) { cy_axonlite_stop($0) }
                } label: {
                    Label(L("Stop Axon Lite"), systemImage: "stop.fill")
                }
                .disabled(working || !mgr.rcready)
                Button(role: .destructive) {
                    run(L("Fast Stop")) { cy_axonlite_stop_fast($0) }
                } label: {
                    Label(L("Fast Cleanup"), systemImage: "bolt.fill")
                }
                .disabled(working || !mgr.rcready)
                Button {
                    cy_axonlite_forget()
                    status = L("Forgot saved state.")
                } label: {
                    Label(L("Forget Saved State"), systemImage: "xmark.circle")
                }
            }
            Section(footer: Text(L("Notification grouping overlay rendered in SpringBoard. Stop or a respring restores stock notifications."))) { EmptyView() }
            CyanideStatusLogBox()
        }
        .navigationTitle("Axon Lite")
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
                mgr.logmsg("[AxonLite] \(label) ok=\(ok)")
            }
        }
    }
}
