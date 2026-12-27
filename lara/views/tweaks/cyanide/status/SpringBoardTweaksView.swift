//
//  SpringBoardTweaksView.swift
//  lara — Experimental: journaled SpringBoard tweaks + lock screen duration.
//  Logic ported from Cyanide's journaled tweaks (AGPL-3.0); renamed without
//  the upstream project name.
//

import SwiftUI

struct SpringBoardTweaksView: View {
    @ObservedObject var mgr: laramgr
    @AppStorage("cy.sb.appLibrary") private var disableAppLibrary: Bool = false
    @AppStorage("cy.sb.iconFlyIn") private var disableIconFlyIn: Bool = false
    @AppStorage("cy.sb.newDots") private var hideNewDots: Bool = false
    @AppStorage("cy.sb.wakeAnim") private var zeroWakeAnim: Bool = false
    @AppStorage("cy.sb.backlightFade") private var zeroBacklightFade: Bool = false
    @AppStorage("cy.sb.doubleTapLock") private var doubleTapLock: Bool = false
    @State private var lockSeconds: String = ""
    @State private var currentLock: Int64 = 0
    @State private var status = ""
    @State private var working = false

    private let tweakNames = [
        L("Disable App Library"), L("Disable Icon Fly-In"), L("Hide New App Dots"),
        L("Zero Wake Animation"), L("Zero Backlight Fade"), L("Double-Tap to Lock"),
        L("Animation Drag Coefficient")
    ]

    var body: some View {
        List {
            Section(header: HeaderLabel(text: L("Tweaks"), icon: "switch.2")) {
                Toggle(L("Disable App Library"), isOn: $disableAppLibrary)
                Toggle(L("Disable Icon Fly-In"), isOn: $disableIconFlyIn)
                Toggle(L("Hide New App Dots"), isOn: $hideNewDots)
                Toggle(L("Zero Wake Animation"), isOn: $zeroWakeAnim)
                Toggle(L("Zero Backlight Fade"), isOn: $zeroBacklightFade)
                Toggle(L("Double-Tap to Lock"), isOn: $doubleTapLock)
            }

            Section(header: HeaderLabel(text: L("Actions"), icon: "wrench.and.screwdriver")) {
                Button {
                    applyAll()
                } label: {
                    if working {
                        HStack { Text(L("Applying…")); Spacer(); ProgressView() }
                    } else {
                        Label(L("Apply SpringBoard Tweaks"), systemImage: "checkmark.circle")
                    }
                }
                .disabled(working || !mgr.rcready)
                if !status.isEmpty {
                    Text(status).font(.caption).foregroundColor(.secondary)
                }
            }

            Section(header: HeaderLabel(text: L("Lock Screen Duration"), icon: "timer")) {
                HStack {
                    Text(L("Current floor"))
                    Spacer()
                    Text(currentLock > 0 ? LF("%lld s", currentLock) : L("Stock"))
                        .foregroundColor(.secondary).monospaced()
                }
                TextField(L("Seconds"), text: $lockSeconds).keyboardType(.numberPad)
                Button {
                    extendLockScreen()
                } label: {
                    Label(L("Apply Lock Screen Duration"), systemImage: "clock")
                }
                .disabled(working || !mgr.rcready || Int64(lockSeconds) == nil)
                Button(role: .destructive) {
                    removeLockScreenDuration()
                } label: {
                    Label(L("Remove Duration Override"), systemImage: "trash")
                }
                .disabled(working || !mgr.rcready)
                Button {
                    refreshLockScreen()
                } label: {
                    Label(L("Read Current Value"), systemImage: "arrow.clockwise")
                }
                .disabled(working || !mgr.rcready)
            }

            Section(header: HeaderLabel(text: L("Undo Journal"), icon: "arrow.uturn.backward")) {
                ForEach(tweakNames.indices, id: \.self) { i in
                    if cy_tweaks_undo_pending(Int32(i)) {
                        HStack {
                            Text(tweakNames[i])
                            Spacer()
                            Button(L("Undo")) {
                                run(L("Undo \(tweakNames[i])")) { cy_tweaks_undo($0, Int32(i)) }
                            }
                            .buttonStyle(.bordered)
                            .disabled(working || !mgr.rcready)
                        }
                    }
                }
            }

            CyanideStatusLogBox()
        }
        .navigationTitle("SpringBoard Tweaks")
        .onAppear {
            cySyncVarRW(mgr)
            refreshLockScreen()
        }
    }

    private func applyAll() {
        guard let proc = cyProcPtr(mgr) else { status = L("RemoteCall on SpringBoard is not ready."); return }
        working = true
        status = L("Applying…")
        let a = disableAppLibrary, b = disableIconFlyIn, c = hideNewDots
        let d = zeroWakeAnim, e = zeroBacklightFade, f = doubleTapLock
        DispatchQueue.global(qos: .userInitiated).async {
            var ok = cy_tweaks_apply(proc, a, b, d, e, f)
            if c {
                ok = cy_tweaks_hide_new_app_dots(proc) && ok
            }
            DispatchQueue.main.async {
                working = false
                status = ok ? L("Applied. Undo or respring to revert.") : L("Apply failed or partially applied. Check the log.")
                mgr.logmsg("[SpringBoardTweaks] apply ok=\(ok)")
            }
        }
    }

    private func refreshLockScreen() {
        guard let proc = cyProcPtr(mgr) else { return }
        DispatchQueue.global(qos: .userInitiated).async {
            let v = cy_tweaks_read_lockscreen(proc)
            DispatchQueue.main.async { currentLock = v > 0 ? v : 0 }
        }
    }

    private func extendLockScreen() {
        guard let proc = cyProcPtr(mgr), let secs = Int64(lockSeconds), secs > 0 else {
            status = L("Enter a positive number of seconds.")
            return
        }
        run(L("Lock Screen Duration")) { cy_tweaks_extend_lockscreen($0, secs) }
        currentLock = secs
    }

    private func removeLockScreenDuration() {
        run(L("Remove Lock Screen Duration")) { cy_tweaks_extend_lockscreen($0, 0) }
        currentLock = 0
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
                mgr.logmsg("[SpringBoardTweaks] \(label) ok=\(ok)")
            }
        }
    }
}
