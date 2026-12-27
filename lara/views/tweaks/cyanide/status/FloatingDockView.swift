//
//  FloatingDockView.swift
//  lara — Experimental: iPad-style floating Dock on iPhone.
//  Logic ported from Cyanide / hxhlb/cyanide (AGPL-3.0).
//

import SwiftUI

struct FloatingDockView: View {
    @ObservedObject var mgr: laramgr
    @State private var status = ""
    @State private var working = false

    var body: some View {
        List {
            Section(header: HeaderLabel(text: L("Actions"), icon: "dock.rectangle")) {
                Button {
                    run(L("Apply")) { cy_floatingdock_apply($0) }
                } label: {
                    Label(L("Apply iPad Dock"), systemImage: "play.fill")
                }
                .disabled(working || !mgr.rcready)
                Button {
                    run(L("Relayout")) { cy_floatingdock_relayout($0) }
                } label: {
                    Label(L("Relayout Dock"), systemImage: "arrow.clockwise")
                }
                .disabled(working || !mgr.rcready)
                Button(role: .destructive) {
                    run(L("Stop")) { cy_floatingdock_stop($0) }
                } label: {
                    Label(L("Stop / Restore Stock Dock"), systemImage: "stop.fill")
                }
                .disabled(working || !mgr.rcready)
                Button {
                    cy_floatingdock_forget()
                    status = L("Forgot saved Dock state.")
                } label: {
                    Label(L("Forget Saved State"), systemImage: "xmark.circle")
                }
                if !status.isEmpty {
                    Text(status).font(.caption).foregroundColor(.secondary)
                }
            }
            Section(footer: Text(L("In memory for the current SpringBoard session; Stop or a respring restores the stock Dock."))) { EmptyView() }
            CyanideStatusLogBox()
        }
        .navigationTitle("Floating Dock")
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
                mgr.logmsg("[FloatingDock] \(label) ok=\(ok)")
            }
        }
    }
}
