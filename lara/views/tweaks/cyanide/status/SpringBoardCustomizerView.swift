//
//  SpringBoardCustomizerView.swift
//  lara — Experimental: dock/grid/label customizer.
//  Logic ported from Cyanide's sbcustomizer (AGPL-3.0).
//

import SwiftUI

struct SpringBoardCustomizerView: View {
    @ObservedObject var mgr: laramgr
    @AppStorage("cy.sbc.dockIcons") private var dockIcons: Int = 4
    @AppStorage("cy.sbc.cols") private var hsCols: Int = 4
    @AppStorage("cy.sbc.rows") private var hsRows: Int = 6
    @AppStorage("cy.sbc.hideLabels") private var hideLabels: Bool = false
    @AppStorage("cy.sbc.arrangePages") private var arrangePages: Bool = false
    @AppStorage("cy.sbc.firstPage") private var firstPageIcons: Int = 0
    @AppStorage("cy.sbc.otherPage") private var otherPageIcons: Int = 0
    @AppStorage("cy.sbc.autoDockApp") private var autoDockApp: Bool = false
    @AppStorage("cy.sbc.dockApp") private var dockAppBundleID: String = ""
    @State private var status = ""
    @State private var working = false

    var body: some View {
        List {
            Section(header: HeaderLabel(text: L("Dock & Grid"), icon: "square.grid.4x3.fill")) {
                Stepper(LF("Dock icons: %d", dockIcons), value: $dockIcons, in: 1...8)
                Stepper(LF("Home columns: %d", hsCols), value: $hsCols, in: 3...8)
                Stepper(LF("Home rows: %d", hsRows), value: $hsRows, in: 3...10)
                Toggle(L("Hide Home Icon Labels"), isOn: $hideLabels)
                Toggle(L("Arrange Pages"), isOn: $arrangePages)
                if arrangePages {
                    Stepper(LF("First page icons: %d", firstPageIcons), value: $firstPageIcons, in: 0...40)
                    Stepper(LF("Other page icons: %d", otherPageIcons), value: $otherPageIcons, in: 0...40)
                }
                Toggle(L("Auto-add App to Dock"), isOn: $autoDockApp)
                if autoDockApp {
                    TextField(L("Dock app bundle ID"), text: $dockAppBundleID)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            }

            Section(header: HeaderLabel(text: L("Label Hooks"), icon: "tag")) {
                Button {
                    run(L("Hide Labels")) { cy_sbcustomizer_hide_labels($0) }
                } label: {
                    Label(L("Hide Labels Now"), systemImage: "eye.slash")
                }
                .disabled(working || !mgr.rcready)
                Button {
                    run(L("Swizzle Hide Labels")) { cy_sbcustomizer_swizzle_labels_hidden($0) }
                } label: {
                    Label(L("Install Durable Hide Labels"), systemImage: "lock.slash")
                }
                .disabled(working || !mgr.rcready)
                Button {
                    run(L("Restore Labels")) { cy_sbcustomizer_restore_labels($0) }
                } label: {
                    Label(L("Restore Label Hooks"), systemImage: "arrow.counterclockwise")
                }
                .disabled(working || !mgr.rcready)
                Button {
                    run(L("Show Dock Labels")) { cy_sbcustomizer_set_dock_labels($0, true, true) }
                } label: {
                    Label(L("Show Dock Labels"), systemImage: "textformat")
                }
                .disabled(working || !mgr.rcready)
                Button {
                    run(L("Swizzle Show Labels")) { cy_sbcustomizer_swizzle_labels_shown($0) }
                } label: {
                    Label(L("Install Show Labels Hook"), systemImage: "textformat.abc")
                }
                .disabled(working || !mgr.rcready)
            }

            Section(header: HeaderLabel(text: L("Apply"), icon: "wrench.and.screwdriver")) {
                Button {
                    apply()
                } label: {
                    if working {
                        HStack { Text(L("Applying…")); Spacer(); ProgressView() }
                    } else {
                        Label(L("Apply Customizer"), systemImage: "checkmark.circle")
                    }
                }
                .disabled(working || !mgr.rcready)
                if !status.isEmpty {
                    Text(status).font(.caption).foregroundColor(.secondary)
                }
            }

            Section(footer: Text(L("In memory for the current SpringBoard session; a respring restores stock layout and labels."))) { EmptyView() }
            CyanideStatusLogBox()
        }
        .navigationTitle("SpringBoard Customizer")
        .onAppear { cySyncVarRW(mgr) }
    }

    private func apply() {
        guard let proc = cyProcPtr(mgr) else { status = L("RemoteCall on SpringBoard is not ready."); return }
        working = true
        status = L("Applying…")
        let di = Int32(dockIcons), cols = Int32(hsCols), rows = Int32(hsRows)
        let hl = hideLabels, ap = arrangePages, fp = Int32(firstPageIcons), op = Int32(otherPageIcons)
        let auto = autoDockApp, bid = dockAppBundleID
        DispatchQueue.global(qos: .userInitiated).async {
            let ok = bid.withCString {
                cy_sbcustomizer_apply(proc, di, cols, rows, hl, ap, fp, op, auto, $0)
            }
            DispatchQueue.main.async {
                working = false
                status = ok ? L("Applied. Respring if layout did not update.") : L("Apply failed. Check the log.")
                mgr.logmsg("[SBCustomizer] apply ok=\(ok)")
            }
        }
    }

    private func run(_ label: String, _ work: @escaping (UnsafeMutableRawPointer) -> Int32) {
        guard let proc = cyProcPtr(mgr) else { status = L("RemoteCall on SpringBoard is not ready."); return }
        working = true
        status = L("Working…")
        DispatchQueue.global(qos: .userInitiated).async {
            let n = work(proc)
            DispatchQueue.main.async {
                working = false
                status = LF("%@: %d item(s).", label, n)
                mgr.logmsg("[SBCustomizer] \(label) result=\(n)")
            }
        }
    }
}
