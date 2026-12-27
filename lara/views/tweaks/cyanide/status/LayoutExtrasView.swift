//
//  LayoutExtrasView.swift
//  lara — Experimental: home grid / dock spacing and icon scaling.
//  Logic ported from Cyanide's layout extras (AGPL-3.0); renamed without the
//  upstream project name.
//

import SwiftUI

struct LayoutExtrasView: View {
    @ObservedObject var mgr: laramgr
    @AppStorage("cy.layout.homeL") private var homeL: Double = 0
    @AppStorage("cy.layout.homeR") private var homeR: Double = 0
    @AppStorage("cy.layout.homeT") private var homeT: Double = 0
    @AppStorage("cy.layout.homeB") private var homeB: Double = 0
    @AppStorage("cy.layout.dockL") private var dockL: Double = 0
    @AppStorage("cy.layout.dockR") private var dockR: Double = 0
    @AppStorage("cy.layout.homeScale") private var homeScalePct: Double = 100
    @AppStorage("cy.layout.dockScale") private var dockScalePct: Double = 100
    @State private var status = ""
    @State private var working = false

    var body: some View {
        List {
            Section(header: HeaderLabel(text: L("Home Grid Spacing"), icon: "square.grid.3x3")) {
                slider(L("Extra Left"), $homeL, -20...60)
                slider(L("Extra Right"), $homeR, -20...60)
                slider(L("Extra Top"), $homeT, -20...120)
                slider(L("Extra Bottom"), $homeB, -20...160)
            }
            Section(header: HeaderLabel(text: L("Dock Spacing"), icon: "dock.rectangle")) {
                slider(L("Dock Extra Left"), $dockL, -16...60)
                slider(L("Dock Extra Right"), $dockR, -16...60)
            }
            Section(header: HeaderLabel(text: L("Icon Scale"), icon: "arrow.up.left.and.arrow.down.right")) {
                slider(L("Home Icon Scale %"), $homeScalePct, 50...150)
                slider(L("Dock Icon Scale %"), $dockScalePct, 50...150)
            }
            Section(header: HeaderLabel(text: L("Actions"), icon: "wrench.and.screwdriver")) {
                Button {
                    apply()
                } label: {
                    if working {
                        HStack { Text(L("Applying…")); Spacer(); ProgressView() }
                    } else {
                        Label(L("Apply Layout Extras"), systemImage: "checkmark.circle")
                    }
                }
                .disabled(working || !mgr.rcready)
                Button(role: .destructive) {
                    run(L("Restore")) { cy_layout_restore($0) }
                } label: {
                    Label(L("Restore Stock Layout"), systemImage: "arrow.counterclockwise")
                }
                .disabled(working || !mgr.rcready)
                if !status.isEmpty {
                    Text(status).font(.caption).foregroundColor(.secondary)
                }
            }
            Section(footer: Text(L("Spacing deltas are added to SpringBoard's defaults. Scale 100% leaves icons unchanged. In memory until respring or Restore."))) { EmptyView() }
            CyanideStatusLogBox()
        }
        .navigationTitle("Layout Extras")
        .onAppear {
            cySyncVarRW(mgr)
            cy_layout_prepare()
        }
    }

    private func slider(_ title: String, _ value: Binding<Double>, _ range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(L(title))
                Spacer()
                Text(String(format: "%.0f", value.wrappedValue)).foregroundColor(.secondary).monospaced()
            }
            Slider(value: value, in: range, step: 1)
        }
    }

    private func apply() {
        guard let proc = cyProcPtr(mgr) else { status = L("RemoteCall on SpringBoard is not ready."); return }
        working = true
        status = L("Applying…")
        let l = homeL, r = homeR, t = homeT, b = homeB
        let dl = dockL, dr = dockR
        let hs = homeScalePct / 100.0, ds = dockScalePct / 100.0
        DispatchQueue.global(qos: .userInitiated).async {
            let ok = cy_layout_apply(proc, l, r, t, b, dl, dr, hs, ds)
            DispatchQueue.main.async {
                working = false
                status = ok ? L("Applied.") : L("Apply failed. Check the log.")
                mgr.logmsg("[LayoutExtras] apply ok=\(ok)")
            }
        }
    }

    private func run(_ label: String, _ work: @escaping (UnsafeMutableRawPointer) -> Bool) {
        guard let proc = cyProcPtr(mgr) else { status = L("RemoteCall on SpringBoard is not ready."); return }
        working = true
        DispatchQueue.global(qos: .userInitiated).async {
            let ok = work(proc)
            DispatchQueue.main.async {
                working = false
                status = ok ? LF("%@ succeeded.", label) : LF("%@ failed. Check the log.", label)
                mgr.logmsg("[LayoutExtras] \(label) ok=\(ok)")
            }
        }
    }
}
