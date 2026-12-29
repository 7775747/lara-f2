//
//  QZRootView.swift
//  轻舟视界 · 底部四个页面
//

import SwiftUI

struct QZRootView: View {
    @EnvironmentObject private var mgr: laramgr
    @State private var tab: Int = 0

    var body: some View {
#if CHEAT_MODE
        QZCheatView()
#else
        TabView(selection: $tab) {
            QZHomeView()
                .tabItem {
                    Label("驱动", systemImage: "bolt.fill")
                }
                .tag(0)

            QZEspView()
                .tabItem {
                    Label("绘制", systemImage: "viewfinder")
                }
                .tag(1)

            QZAimView()
                .tabItem {
                    Label("自瞄", systemImage: "scope")
                }
                .tag(2)

            QZSettingsView()
                .tabItem {
                    Label("设置", systemImage: "slider.horizontal.3")
                }
                .tag(3)
        }
        .tint(QZ.neon)
#endif
    }
}

#if CHEAT_MODE
struct QZCheatView: View {
    @EnvironmentObject private var mgr: laramgr
    @State private var status = "点「一键开启」"
    @State private var busy = false
    @State private var waitKernel = false
    @State private var lines: [String] = []
    @State private var boxes: [CGRect] = []
    @State private var screenSize = CGSize(width: 2622, height: 1206)

    var body: some View {
        ZStack {
            QZBackground()
            ScrollView {
                VStack(spacing: 12) {
                    Text("轻舟一键")
                        .font(.system(size: 30, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                    Text("和平精英 · 一键")
                        .font(.system(size: 12))
                        .foregroundColor(QZ.dim)

                    Button {
                        oneTap()
                    } label: {
                        Text(busy ? "正在读…" : "一键开启")
                            .font(.system(size: 20, weight: .heavy))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                    }
                    .buttonStyle(QZPrimaryButtonStyle(tint: QZ.neon))
                    .disabled(busy)

                    Text(status)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(QZ.dim)

                    if !boxes.isEmpty {
                        GeometryReader { geo in
                            let s = min(geo.size.width / screenSize.width, geo.size.height / screenSize.height)
                            ZStack(alignment: .topLeading) {
                                Rectangle().strokeBorder(QZ.neon.opacity(0.5), lineWidth: 1)
                                ForEach(0..<boxes.count, id: \.self) { i in
                                    let b = boxes[i]
                                    Rectangle().stroke(QZ.neon, lineWidth: 2)
                                        .frame(width: b.width * s, height: b.height * s)
                                        .offset(x: b.minX * s, y: b.minY * s)
                                }
                            }
                        }
                        .aspectRatio(screenSize.width / screenSize.height, contentMode: .fit)
                    }

                    if !lines.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            ForEach(0..<lines.count, id: \.self) { i in
                                Text(lines[i])
                                    .font(.system(size: 10, design: .monospaced))
                                    .foregroundColor(QZ.dim)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }
                }
                .padding(16)
            }
        }
        .onChange(of: mgr.dsready) { ok in
            if ok && waitKernel {
                waitKernel = false
                oneTap()
            }
        }
    }

    private func parsePoint(_ line: String) -> CGPoint? {
        guard let r = line.range(of: "屏=(") else { return nil }
        let rest = line[r.upperBound...]
        guard let close = rest.firstIndex(of: ")") else { return nil }
        let parts = rest[..<close].split(separator: ",")
        if parts.count == 2,
           let x = Double(parts[0].trimmingCharacters(in: .whitespaces)),
           let y = Double(parts[1].trimmingCharacters(in: .whitespaces)) {
            return CGPoint(x: x, y: y)
        }
        return nil
    }

    private func oneTap() {
        if busy { return }
        if !mgr.dsready {
            busy = true
            waitKernel = true
            status = "启动内核…（完了自动接着走）"
            mgr.run()
            busy = false
            return
        }
        busy = true
        status = "找进程 → 挂接 → 读基址 → 扫描…"
        DispatchQueue.global(qos: .userInitiated).async {
            var pid: Int32 = 0
            let list = qzListProcesses()
            if let e = list.first(where: { $0.name.lowercased().hasPrefix("shadowtracker") }) { pid = e.pid }
            if pid == 0 {
                var buf = [CChar](repeating: 0, count: 64)
                var p: Int32 = 0
                qz_krw_verbose(0)
                let hit = qz_find_game_proc(&p, &buf, Int32(buf.count))
                qz_krw_verbose(1)
                if hit == 1 && p > 0 { pid = p }
            }
            if pid == 0 {
                DispatchQueue.main.async { status = "没找到和平精英进程"; busy = false }
                return
            }
            var pmap: UInt64 = 0
            qz_krw_verbose(0)
            let rc1 = Int(krw_pid_pmap(UInt32(pid), &pmap))
            qz_krw_verbose(1)
            if rc1 != 0 || pmap == 0 {
                DispatchQueue.main.async { status = "挂接失败 rc=\(rc1)"; busy = false }
                return
            }
            var base: UInt64 = 0
            var sz: UInt64 = 0
            qz_krw_verbose(0)
            let rc2 = Int(qz_find_main_image(UInt32(pid), pmap, &base, &sz))
            qz_krw_verbose(1)
            if rc2 != 1 || base == 0 {
                DispatchQueue.main.async { status = "读基址失败 rc=\(rc2)"; busy = false }
                return
            }
            let sb = UIScreen.main.bounds
            let ss = UIScreen.main.scale
            let w = Double(max(sb.width, sb.height) * ss)
            let h = Double(min(sb.width, sb.height) * ss)
            qz_set_screen(w, h)
            qz_krw_verbose(0)
            qz_krw_silent(1)
            _ = qz_one_shot(UInt32(pid), pmap, base)
            _ = qz_probe_w2s(UInt32(pid), pmap, base)
            qz_krw_silent(0)
            qz_krw_verbose(1)
            let all = globallogger.allLogText()
            let ls = all.split(separator: "\n").map(String.init)
            let show = ls.filter { $0.hasPrefix("[one]") || $0.hasPrefix("[w2s]") }
            let recent = Array(show.suffix(40))
            var bxs: [CGRect] = []
            for line in recent where line.hasPrefix("[w2s] 人[") {
                if let p = self.parsePoint(line) {
                    bxs.append(CGRect(x: p.x - 40, y: p.y - 170, width: 80, height: 170))
                }
            }
            DispatchQueue.main.async {
                lines = recent
                boxes = bxs
                screenSize = CGSize(width: w, height: h)
                status = "完成：\(bxs.count) 个屏幕内"
                busy = false
                QZNotifier.shared.send("一键完成：\(bxs.count) 个屏幕内")
            }
        }
    }
}
#endif
