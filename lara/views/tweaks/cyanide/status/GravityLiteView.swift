//
//  GravityLiteView.swift
//  lara — Experimental: Gravity Lite home-screen physics.
//  Logic ported from Cyanide's gravitylite (AGPL-3.0).
//

import SwiftUI

struct GravityLiteView: View {
    @ObservedObject var mgr: laramgr
    @AppStorage("cy.gravity.dock") private var includeDock: Bool = false
    @AppStorage("cy.gravity.rotation") private var allowsRotation: Bool = false
    @AppStorage("cy.gravity.magnitude") private var magnitude: Double = 1.0
    @AppStorage("cy.gravity.bounce") private var bounce: Double = 0.2
    @AppStorage("cy.gravity.friction") private var friction: Double = 0.1
    @AppStorage("cy.gravity.resistance") private var resistance: Double = 0.1
    @AppStorage("cy.gravity.angular") private var angularResistance: Double = 0.1
    @AppStorage("cy.gravity.explosion") private var explosionForce: Double = 1.0
    @State private var status = ""
    @State private var working = false

    var body: some View {
        List {
            Section(header: HeaderLabel(text: L("Options"), icon: "arrow.down.circle")) {
                Toggle(L("Include Dock"), isOn: $includeDock)
                Toggle(L("Allows Rotation"), isOn: $allowsRotation)
                sliderRow(L("Magnitude"), $magnitude, 0.1...3.0)
                sliderRow(L("Bounce"), $bounce, 0.0...1.0)
                sliderRow(L("Friction"), $friction, 0.0...1.0)
                sliderRow(L("Resistance"), $resistance, 0.0...1.0)
                sliderRow(L("Angular Resistance"), $angularResistance, 0.0...1.0)
                sliderRow(L("Explosion Force"), $explosionForce, 0.1...5.0)
            }
            Section(header: HeaderLabel(text: L("Actions"), icon: "wrench.and.screwdriver")) {
                Button {
                    applyGravity()
                } label: {
                    if working {
                        HStack { Text(L("Working…")); Spacer(); ProgressView() }
                    } else {
                        Label(L("Start Gravity"), systemImage: "play.fill")
                    }
                }
                .disabled(working || !mgr.rcready)
                Button {
                    run(L("Explode")) { cy_gravitylite_explosion($0, explosionForce) }
                } label: {
                    Label(L("Explosion"), systemImage: "burst.fill")
                }
                .disabled(working || !mgr.rcready)
                Button(role: .destructive) {
                    run(L("Stop")) { cy_gravitylite_stop($0) }
                } label: {
                    Label(L("Stop / Restore Icons"), systemImage: "stop.fill")
                }
                .disabled(working || !mgr.rcready)
                Button {
                    cy_gravitylite_forget()
                    status = L("Forgot saved state.")
                } label: {
                    Label(L("Forget Saved State"), systemImage: "xmark.circle")
                }
                if !status.isEmpty {
                    Text(status).font(.caption).foregroundColor(.secondary)
                }
            }
            Section(footer: Text(L("In memory for the current SpringBoard session; Stop or a respring restores normal icon layout."))) { EmptyView() }
            CyanideStatusLogBox()
        }
        .navigationTitle("Gravity Lite")
        .onAppear { cySyncVarRW(mgr) }
    }

    private func sliderRow(_ title: String, _ value: Binding<Double>, _ range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(L(title))
                Spacer()
                Text(String(format: "%.2f", value.wrappedValue)).foregroundColor(.secondary).monospaced()
            }
            Slider(value: value, in: range)
        }
    }

    private func applyGravity() {
        guard let proc = cyProcPtr(mgr) else { status = L("RemoteCall on SpringBoard is not ready."); return }
        let obj: [String: Any] = [
            "includeDock": includeDock, "allowsRotation": allowsRotation,
            "magnitude": magnitude, "bounce": bounce, "friction": friction,
            "resistance": resistance, "angularResistance": angularResistance,
            "explosionForce": explosionForce
        ]
        let data = (try? JSONSerialization.data(withJSONObject: obj)) ?? Data("{}".utf8)
        let json = String(data: data, encoding: .utf8) ?? "{}"
        working = true
        status = L("Working…")
        DispatchQueue.global(qos: .userInitiated).async {
            let ok = json.withCString { cy_gravitylite_apply(proc, $0) }
            DispatchQueue.main.async {
                working = false
                status = ok ? L("Gravity started.") : L("Gravity failed. Check the log.")
                mgr.logmsg("[GravityLite] apply ok=\(ok)")
            }
        }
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
                mgr.logmsg("[GravityLite] \(label) ok=\(ok)")
            }
        }
    }
}
