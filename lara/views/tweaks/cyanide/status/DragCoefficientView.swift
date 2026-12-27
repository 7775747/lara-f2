//
//  DragCoefficientView.swift
//  lara — Experimental: override SpringBoard's animation drag coefficient.
//  Logic ported from Cyanide (AGPL-3.0); renamed without upstream project name.
//

import SwiftUI

struct DragCoefficientView: View {
    @ObservedObject var mgr: laramgr
    @AppStorage("cy.drag.coefficient") private var coefficient: Double = 1.0
    @State private var status = ""
    @State private var working = false

    var body: some View {
        List {
            Section(header: HeaderLabel(text: L("Coefficient"), icon: "speedometer")) {
                HStack {
                    Text(L("Value"))
                    Spacer()
                    Text(String(format: "%.2f", coefficient)).foregroundColor(.secondary).monospaced()
                }
                Slider(value: $coefficient, in: 0.1...2.0, step: 0.05)
                Text(L("Below 1.0 speeds up SpringBoard animations; above 1.0 slows them down."))
                    .font(.caption).foregroundColor(.secondary)
            }
            Section(header: HeaderLabel(text: L("Actions"), icon: "wrench.and.screwdriver")) {
                Button {
                    apply(coefficient)
                } label: {
                    if working {
                        HStack { Text(L("Applying…")); Spacer(); ProgressView() }
                    } else {
                        Label(L("Apply Coefficient"), systemImage: "checkmark.circle")
                    }
                }
                .disabled(working || !mgr.rcready)
                Button {
                    coefficient = 1.0
                    apply(1.0)
                } label: {
                    Label(L("Reset to 1.0"), systemImage: "arrow.counterclockwise")
                }
                .disabled(working || !mgr.rcready)
                if !status.isEmpty {
                    Text(status).font(.caption).foregroundColor(.secondary)
                }
            }
            CyanideStatusLogBox()
        }
        .navigationTitle("Animation Speed")
        .onAppear { cySyncVarRW(mgr) }
    }

    private func apply(_ value: Double) {
        guard let proc = cyProcPtr(mgr) else { status = L("RemoteCall on SpringBoard is not ready."); return }
        working = true
        status = L("Applying…")
        DispatchQueue.global(qos: .userInitiated).async {
            let ok = cy_drag_apply(proc, value)
            DispatchQueue.main.async {
                working = false
                status = ok ? L("Applied.") : L("Apply failed. Check the log.")
                mgr.logmsg("[DragCoefficient] apply \(value) ok=\(ok)")
            }
        }
    }
}
