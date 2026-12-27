//
//  CarPlaySiriView.swift
//  lara — Experimental: CarPlay without Siri.
//  Logic ported from Cyanide (AGPL-3.0).
//

import SwiftUI

struct CarPlaySiriView: View {
    @ObservedObject var mgr: laramgr
    @State private var status = ""
    @State private var connected = false
    @State private var working = false

    var body: some View {
        List {
            Section(header: HeaderLabel(text: L("Status"), icon: "car")) {
                HStack {
                    Text(L("CarPlay process"))
                    Spacer()
                    Text(L(connected ? "Running" : "Not connected"))
                        .foregroundColor(connected ? .green : .secondary)
                }
                if !status.isEmpty {
                    Text(status).font(.caption).foregroundColor(.secondary)
                }
            }
            Section(header: HeaderLabel(text: L("Actions"), icon: "wrench.and.screwdriver")) {
                Button {
                    connected = cy_carplaysiri_connected()
                    status = L("Refreshed.")
                } label: {
                    Label(L("Check Connection"), systemImage: "arrow.clockwise")
                }
                Button {
                    apply()
                } label: {
                    if working {
                        HStack { Text(L("Working…")); Spacer(); ProgressView() }
                    } else {
                        Label(L("Lift Siri Lock-Out"), systemImage: "checkmark.circle")
                    }
                }
                .disabled(working || !mgr.dsready)
            }
            Section(footer: Text(L("Apply while the car is connected. Attaches to the CarPlay process and makes its Siri monitor answer YES for this connection."))) { EmptyView() }
            CyanideStatusLogBox()
        }
        .navigationTitle("CarPlay without Siri")
        .onAppear {
            cySyncVarRW(mgr)
            connected = cy_carplaysiri_connected()
        }
    }

    private func apply() {
        working = true
        status = L("Attaching to CarPlay…")
        DispatchQueue.global(qos: .userInitiated).async {
            let r = cy_carplaysiri_apply()
            DispatchQueue.main.async {
                working = false
                switch r {
                case 0: status = L("CarPlay works without Siri until the car disconnects.")
                case 1: status = L("CarPlay isn't connected.")
                case 2: status = L("This iOS version has no known Siri check.")
                default: status = L("Apply failed. Check the log.")
                }
                mgr.logmsg("[CarPlaySiri] apply result=\(r)")
            }
        }
    }
}
