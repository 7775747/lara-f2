//
//  SwitcherAutoCloseView.swift
//  lara — Experimental: auto-close App Switcher cards of helper apps.
//  Logic ported from Cyanide (AGPL-3.0).
//

import SwiftUI

struct SwitcherAutoCloseView: View {
    @ObservedObject var mgr: laramgr
    @AppStorage("SwitcherAutoCloseBundles") private var bundles: String = ""
    @State private var status = ""
    @State private var working = false

    var body: some View {
        List {
            Section(header: HeaderLabel(text: L("Apps"), icon: "apps.iphone.building")) {
                TextField(L("Bundle IDs separated by spaces or commas"), text: $bundles, axis: .vertical)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .lineLimit(3...6)
            }
            Section(header: HeaderLabel(text: L("Actions"), icon: "wrench.and.screwdriver")) {
                Button {
                    run(L("Apply")) { proc in
                        bundles.withCString { cy_autoclose_apply(proc, $0) }
                    }
                } label: {
                    Label(L("Apply Auto-Close List"), systemImage: "checkmark.circle")
                }
                .disabled(working || !mgr.rcready || bundles.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                Button(role: .destructive) {
                    run(L("Stop")) { cy_autoclose_stop($0) }
                } label: {
                    Label(L("Stop Auto-Close"), systemImage: "stop.fill")
                }
                .disabled(working || !mgr.rcready)
                Button {
                    cy_autoclose_forget()
                    status = L("Forgot saved state.")
                } label: {
                    Label(L("Forget Saved State"), systemImage: "xmark.circle")
                }
                if !status.isEmpty {
                    Text(status).font(.caption).foregroundColor(.secondary)
                }
            }
            Section(footer: Text(L("When one of the listed apps quits, SpringBoard removes its App Switcher card. Lives in SpringBoard until a respring."))) { EmptyView() }
            CyanideStatusLogBox()
        }
        .navigationTitle("Auto-Close Switcher")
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
                mgr.logmsg("[AutoClose] \(label) ok=\(ok)")
            }
        }
    }
}
