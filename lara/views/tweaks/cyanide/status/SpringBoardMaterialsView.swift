//
//  SpringBoardMaterialsView.swift
//  lara — Experimental: SpringBoard material backgrounds via CoreMaterial
//  override recipes (ported from Cyanide's sb_materials, AGPL-3.0).
//

import SwiftUI
import UIKit

struct SpringBoardMaterialsView: View {
    @ObservedObject var mgr: laramgr
    @State private var items: [[String: Any]] = []
    @State private var modes: [String: Int] = [:]
    @State private var colors: [String: [Double]] = [:]
    @State private var blurs: [String: Double] = [:]
    @State private var status = ""
    @State private var working = false

    var body: some View {
        List {
            Section(header: HeaderLabel(text: L("Status"), icon: "square.3.layers.3d")) {
                if !status.isEmpty { Text(status).font(.caption).foregroundColor(.secondary) }
                Button {
                    loadItems()
                } label: {
                    Label(L("Reload Items"), systemImage: "arrow.clockwise")
                }
            }
            ForEach(items.indices, id: \.self) { i in
                let item = items[i]
                let key = item["key"] as? String ?? ""
                Section(header: HeaderLabel(text: L(item["title"] as? String ?? key), icon: item["icon"] as? String ?? "square.fill")) {
                    Picker(L("Mode"), selection: modeBinding(key)) {
                        Text(L("Visible")).tag(0)
                        Text(L("Color")).tag(1)
                        Text(L("Disabled")).tag(2)
                    }
                    .pickerStyle(.segmented)
                    if (modes[key] ?? 0) == 1 {
                        HStack {
                            Text(L("Color"))
                            Spacer()
                            ColorPicker("", selection: colorBinding(key), supportsOpacity: true)
                                .labelsHidden()
                                .frame(width: 44)
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(L("Blur"))
                                Spacer()
                                Text(String(format: "%.0f", blurs[key] ?? (item["defaultBlur"] as? Double ?? 20)))
                                    .foregroundColor(.secondary).monospaced()
                            }
                            Slider(value: blurBinding(key, defaultBlur: item["defaultBlur"] as? Double ?? 20), in: 0...60, step: 1)
                        }
                    }
                }
            }
            Section(header: HeaderLabel(text: L("Actions"), icon: "wrench.and.screwdriver")) {
                Button {
                    apply(reset: false)
                } label: {
                    if working {
                        HStack { Text(L("Applying…")); Spacer(); ProgressView() }
                    } else {
                        Label(L("Apply SpringBoard Tools"), systemImage: "checkmark.circle")
                    }
                }
                .disabled(working || !mgr.rcready || items.isEmpty)
                Button {
                    apply(reset: true)
                } label: {
                    Label(L("Reset All to Visible"), systemImage: "arrow.counterclockwise")
                }
                .disabled(working || !mgr.rcready || items.isEmpty)
            }
            Section(footer: Text(L("In memory for the current SpringBoard session; a respring restores Apple's recipes."))) { EmptyView() }
            CyanideStatusLogBox()
        }
        .navigationTitle("SpringBoard Materials")
        .onAppear {
            cySyncVarRW(mgr)
            loadItems()
        }
    }

    private func loadItems() {
        var buf = cyCStringBuffer(8192)
        cy_sbmat_items_json(&buf, buf.count)
        let json = cyString(from: buf)
        if let data = json.data(using: .utf8),
           let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] {
            items = arr
            for item in arr {
                guard let key = item["key"] as? String else { continue }
                if modes[key] == nil { modes[key] = 0 }
                if colors[key] == nil { colors[key] = [0.5, 0.5, 0.5, 1.0] }
                if blurs[key] == nil { blurs[key] = item["defaultBlur"] as? Double ?? 20 }
            }
        }
    }

    private func modeBinding(_ key: String) -> Binding<Int> {
        Binding(get: { modes[key] ?? 0 }, set: { modes[key] = $0 })
    }

    private func colorBinding(_ key: String) -> Binding<Color> {
        Binding(get: {
            let c = colors[key] ?? [0.5, 0.5, 0.5, 1.0]
            return Color(red: c[0], green: c[1], blue: c[2], opacity: c[3])
        }, set: { newColor in
            let ui = UIColor(newColor)
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            ui.getRed(&r, green: &g, blue: &b, alpha: &a)
            colors[key] = [Double(r), Double(g), Double(b), Double(a)]
        })
    }

    private func blurBinding(_ key: String, defaultBlur: Double) -> Binding<Double> {
        Binding(get: { blurs[key] ?? defaultBlur }, set: { blurs[key] = $0 })
    }

    private func apply(reset: Bool) {
        guard let proc = cyProcPtr(mgr) else { status = L("RemoteCall on SpringBoard is not ready."); return }
        var config: [String: [String: Any]] = [:]
        for item in items {
            guard let key = item["key"] as? String else { continue }
            let mode = reset ? 0 : (modes[key] ?? 0)
            config[key] = [
                "mode": mode,
                "color": colors[key] ?? [0.5, 0.5, 0.5, 1.0],
                "blur": blurs[key] ?? (item["defaultBlur"] as? Double ?? 20)
            ]
        }
        let data = (try? JSONSerialization.data(withJSONObject: config)) ?? Data("{}".utf8)
        let json = String(data: data, encoding: .utf8) ?? "{}"
        working = true
        status = L("Applying…")
        DispatchQueue.global(qos: .userInitiated).async {
            var why = cyCStringBuffer(512)
            let ok = json.withCString { cy_sbmat_apply(proc, $0, &why, why.count) }
            let msg = cyString(from: why)
            DispatchQueue.main.async {
                working = false
                if ok {
                    if reset {
                        for k in modes.keys { modes[k] = 0 }
                    }
                    status = L("Applied. Respring if a surface did not refresh.")
                } else {
                    status = msg.isEmpty ? L("Apply failed. Check the log.") : msg
                }
                mgr.logmsg("[SBMaterials] apply ok=\(ok) \(msg)")
            }
        }
    }
}
