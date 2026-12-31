//
//  KernelSelfCheck.swift
//  Van-内核 v1.1.4 —— 4 项内核自检 + 崩溃记忆（上次崩点自动跳过）
//

import Foundation
import Combine

struct VKCheckItem: Identifiable {
    let id: String
    let title: String
    let ok: Bool
    let detail: String
}

final class VKKernelModel: ObservableObject {
    @Published var injecting = false
    @Published var ready = false
    @Published var checks: [VKCheckItem] = []
    @Published var tip = "点「开启内核」开始（Terminus ANE → kread/kwrite）"
    @Published var deviceLine = ""
    @Published var tableLine = ""
    @Published var tableOK = false
    @Published var offsetsLine = ""
    @Published var offsetsOK = false
    @Published var rcLine = ""
    @Published var rcOK = false
    @Published var autoLine = ""
    @Published var cacheLine = ""
    @Published var exitLine = ""
    @Published var remoteLine = ""
    @Published var refreshing = false
    @Published var skipIds: [String] = []
    @Published var history: [String] = []

    private let kAttempt = "vk.attempt.current"
    private let kSkip = "vk.skip.ids"
    private let kHistory = "vk.fail.history"

    init() {
        recover()
    }

    static func stamp() -> String {
        let f = DateFormatter()
        f.dateFormat = "MM-dd HH:mm:ss"
        return f.string(from: Date())
    }

    // 启动：上次「要试 X」没清掉 = 上次崩在 X → 自动跳过 X
    func recover() {
        let d = UserDefaults.standard
        var sk = d.stringArray(forKey: kSkip) ?? []
        var hist = d.stringArray(forKey: kHistory) ?? []
        if let att = d.string(forKey: kAttempt), !att.isEmpty {
            if !sk.contains(att) { sk.append(att) }
            hist.append("\(Self.stamp()) 上次崩在 \(att) → 已自动跳过")
            d.removeObject(forKey: kAttempt)
        }
        if hist.count > 40 { hist = Array(hist.suffix(40)) }
        d.set(sk, forKey: kSkip)
        d.set(hist, forKey: kHistory)
        d.synchronize()
        skipIds = sk
        history = hist
    }

    func clearSkips() {
        let d = UserDefaults.standard
        d.set([String](), forKey: kSkip)
        d.removeObject(forKey: kAttempt)
        d.synchronize()
        skipIds = []
    }

    func beginAttempt(_ id: String) {
        let d = UserDefaults.standard
        d.set(id, forKey: kAttempt)
        d.synchronize()
    }

    func endAttempt() {
        let d = UserDefaults.standard
        d.removeObject(forKey: kAttempt)
        d.synchronize()
    }

    /// 启动时：机型表 + ios-offsets-db 偏移表匹配（未命中 fail-closed）
    func bootstrap() {
        deviceLine = "\(VKDeviceCatalog.machine) / \(VKDeviceCatalog.build)"
        if let e = VKDeviceCatalog.shared.matchCurrent() {
            tableOK = true
            tableLine = "机型表命中：\(e.file)（内置 \(VKDeviceCatalog.shared.files.count) 份）"
        } else {
            tableOK = false
            tableLine = VKDeviceCatalog.shared.matchError ?? "机型表未命中 → 不支持"
        }
        if let e = VKOffsetsDB.shared.match(machine: VKDeviceCatalog.machine, build: VKDeviceCatalog.build) {
            offsetsOK = true
            offsetsLine = "偏移表命中：v\(e.version) \(e.build) · \(e.offsets) 条（内置 \(VKOffsetsDB.shared.bundleCount) 份）"
        } else {
            offsetsOK = false
            offsetsLine = "ios-offsets-db 未收录 \(VKDeviceCatalog.machine) / \(VKDeviceCatalog.build) → 不支持"
        }
        loadLastGoodCache()
        if let rc = VKRemoteCallProfiles.shared.match(machine: VKDeviceCatalog.machine, build: VKDeviceCatalog.build) {
            rcOK = true
            rcLine = String(format: "RemoteCall 表：v%@ \(rc.build) · \(rc.offsets.count) 条 · va %d-bit tag_mask 0x%llx（内置 %d 份）",
                            rc.version, rc.vaBits, rc.tagMask, VKRemoteCallProfiles.shared.count)
        } else {
            rcOK = false
            rcLine = "RemoteCall 表未收录 \(VKDeviceCatalog.machine) / \(VKDeviceCatalog.build) → 不支持"
        }
    }

    /// 联网更新偏移表（多来源按序回退；成功后覆盖本地）
    func refreshOffsets() {
        guard !refreshing else { return }
        refreshing = true
        remoteLine = "联网更新中…（profiles 服务 → GitHub API → jsDelivr → ghproxy → raw）"
        let ver = VKOffsetsDB.shared.match(machine: VKDeviceCatalog.machine, build: VKDeviceCatalog.build)?.version
        VKOffsetsDB.shared.refresh(machine: VKDeviceCatalog.machine, build: VKDeviceCatalog.build,
                                   version: ver) { ok, msg in
            self.refreshing = false
            self.remoteLine = msg
            if ok { self.bootstrap() }
        }
    }

    /// 「开启内核」：机型表未命中不执行；自检未过就停
    func startKernel() {
        guard !injecting else { return }
        guard VKDeviceCatalog.shared.matchCurrent() != nil else {
            tip = "不支持此机型/系统，不会执行：\(VKDeviceCatalog.shared.matchError ?? "")"
            return
        }
        guard offsetsOK else {
            tip = "ios-offsets-db 没有本机偏移表，不执行（fail-closed）"
            return
        }
        guard rcOK else {
            tip = "RemoteCall 表没有本机条目，不执行（fail-closed）"
            return
        }
        if ready || vk_kernel_ready() != 0 {
            runChecks()
            return
        }
        if skipIds.contains("kernel.inject") {
            tip = "上次崩在 kernel.inject，已自动跳过；点「清除跳过记录」后可重试"
            return
        }
        beginAttempt("kernel.inject")
        injecting = true
        tip = "正在开启内核…（Terminus ANE → kread/kwrite）"
        DispatchQueue.global(qos: .userInitiated).async {
            let pr = vk_profile_prepare()
            // 用 ios-offsets-db 的表覆盖/补齐偏移（远端表优先，其次包内表）
            var applyNote = ""
            if let eff = VKOffsetsDB.shared.effectiveValues(machine: VKDeviceCatalog.machine,
                                                            build: VKDeviceCatalog.build) {
                let r = VKOffsetsDB.shared.apply(eff.values)
                applyNote = "偏移表 \(eff.source)：\(eff.values.count) 条 → off_* 命中 \(r.applied)（未映射 \(r.missing)）"
            } else {
                applyNote = "偏移表取不到（fail-closed）"
            }
            // 自动偏移：Terminus kpf（OffsetFinder2 移植）从本机 kernelcache 现算并写入 gProfileExtra
            let kpfRC = vk_autooffset_run()
            let kpfNote = String(cString: vk_autooffset_summary())
            DispatchQueue.main.async { self.autoLine = kpfNote }
            _ = kpfRC
            // L1ght RemoteCall 表（含 va_layout）也写进偏移全局量
            var rcNote = ""
            if let e = VKRemoteCallProfiles.shared.match(machine: VKDeviceCatalog.machine,
                                                         build: VKDeviceCatalog.build) {
                let r2 = VKRemoteCallProfiles.shared.apply(e)
                rcNote = "RemoteCall 表：\(e.offsets.count) 条 → off_* 命中 \(r2.applied)（未映射 \(r2.missing)）"
            }
            DispatchQueue.main.async { self.remoteLine = applyNote + "　" + rcNote }
            let rc: Int32 = (pr == 0) ? vk_kernel_start() : Int32(pr)
            let st = String(cString: vk_status_text())
            DispatchQueue.main.async {
                self.injecting = false
                self.endAttempt()
                if pr != 0 {
                    self.tip = "offsets profile 不可用（vk_profile_prepare=\(pr)）"
                    return
                }
                if rc != 0 {
                    let step = String(cString: vk_last_step())
                    self.tip = "内核开启失败：rc=\(rc)（真实 rc=\(vk_last_rc()) step=\(step)）\(st)"
                    return
                }
                self.runChecks()
            }
        }
    }

    /// 4 项自检：kread 魔数 / kwrite 写回 / KASLR / socket 载体
    func runChecks() {
        var list: [VKCheckItem] = []
        let kbase = vk_kernel_base()

        // 1) kread 魔数（双读一致重试：同一地址连读两次相同才接受，最多 8 次）
        var magic: UInt64 = 0
        let magicRC = vk_kread64_consistent(kbase, &magic)
        let magicOK = (magicRC == 0) && (magic == 0x0100000cfeedfacf)
        list.append(VKCheckItem(id: "kread", title: "kread 魔数", ok: magicOK,
            detail: String(format: "0x%llx → 0x%llx（期望 0x100000cfeedfacf）", kbase, magic)))

        // 2) kwrite 写回（scratch 单元 写→读→还原）
        let cell = vk_scratch_cell()
        var kwOK = false
        var kwDetail = "取不到 scratch 单元"
        if cell != 0 {
            let orig = vk_kread64(cell)
            let pat: UInt64 = 0x4141414141414141
            _ = vk_kwrite64(cell, pat)
            let got = vk_kread64(cell)
            _ = vk_kwrite64(cell, orig)
            let back = vk_kread64(cell)
            kwOK = (got == pat) && (back == orig)
            kwDetail = String(format: "0x%llx 写→读 0x%llx，还原 0x%llx", cell, got, back)
        }
        list.append(VKCheckItem(id: "kwrite", title: "kwrite 写回", ok: kwOK, detail: kwDetail))

        // 3) KASLR
        let slide = vk_kernel_slide()
        let sb = vk_static_kernel_base()
        let fileset = sb &- 0x8000
        let kaslrOK = sb != 0 && slide != 0 && (slide & 0x3fff) == 0 && kbase == (fileset &+ slide)
        list.append(VKCheckItem(id: "kaslr", title: "KASLR", ok: kaslrOK,
            detail: String(format: "slide=0x%llx static=0x%llx", slide, sb)))

        // 4) socket 载体
        let sock = vk_carrier_active() != 0
        list.append(VKCheckItem(id: "socket", title: "socket 载体", ok: sock,
            detail: sock ? "socket carrier 活跃（MTE-safe）" : "socket 载体未启用（ANE 直读）"))

        checks = list
        ready = list.allSatisfy { $0.ok }
        tip = ready ? "内核已就绪 · 4/4 全绿" : "内核自检未全绿：看 ❌ 项"
        if ready { saveLastGoodCache() }
    }
}

// MARK: - 上次成功缓存（plist / UserDefaults，校验过再用）

extension VKKernelModel {
    private var cacheKey: String { "vk.cache.lastgood" }

    func loadLastGoodCache() {
        guard let d = UserDefaults.standard.dictionary(forKey: cacheKey),
              let b = d["build"] as? String, b == VKDeviceCatalog.build,
              let slide = (d["slide"] as? NSNumber)?.uint64Value,
              let base = (d["base"] as? NSNumber)?.uint64Value,
              let sb = (d["static"] as? NSNumber)?.uint64Value, sb != 0, slide != 0,
              (slide & 0x3fff) == 0, base == ((sb &- 0x8000) &+ slide) else {
            cacheLine = ""
            return
        }
        let ts = (d["at"] as? Double) ?? 0
        let f = DateFormatter(); f.dateFormat = "MM-dd HH:mm"
        cacheLine = String(format: "缓存：上次成功 slide=0x%llx base=0x%llx（已校验 %@）",
                           slide, base, f.string(from: Date(timeIntervalSince1970: ts)))
    }

    func saveLastGoodCache() {
        let d: [String: Any] = ["machine": VKDeviceCatalog.machine,
                                "build": VKDeviceCatalog.build,
                                "slide": vk_kernel_slide(),
                                "base": vk_kernel_base(),
                                "static": vk_static_kernel_base(),
                                "at": Date().timeIntervalSince1970]
        UserDefaults.standard.set(d, forKey: cacheKey)
        loadLastGoodCache()
    }
}

// MARK: - 安全退出（v1.0.4）

extension VKKernelModel {
    /// 清理顺序：停止读取 → 自建 UI/window → 释放内核会话 → 异常端口/guard → 清「正在尝试」标记
    @discardableResult
    func safeExit(reason: String, stopReader: () -> Void) -> [String] {
        var lg: [String] = []
        lg.append("[exit] (\(reason)) 开始安全退出")
        stopReader()
        lg.append("[exit] 1/5 停止读取/绘制循环 ok")
        lg.append("[exit] 2/5 拆除/隐藏自建 UI or window：无（未建任何 SpringBoard window）ok")
        let rc = vk_kernel_stop()
        vk_game_reset()
        lg.append("[exit] 3/5 释放内核会话 krw_fini rc=\(rc) ok（socket 队列/页锁随 krw_fini 恢复）")
        lg.append("[exit] 4/5 异常端口/guard：本流程未安装（无残留）ok")
        endAttempt()
        lg.append("[exit] 5/5 清除「正在尝试」标记 ok")
        injecting = false
        ready = false
        checks = []
        tip = "已安全退出（\(reason)）— 点「开启内核」可重新开始"
        exitLine = lg.joined(separator: "\n")
        for l in lg { print(l) }
        return lg
    }
}

// MARK: - 复制日志（v1.0.5）

extension VKKernelModel {
    func copyLogText(reader: VKGameReader) -> String {
        var L: [String] = []
        L.append("== Van-内核 v1.1.4 日志 ==")
        L.append("机型: \(VKDeviceCatalog.machine) / \(VKDeviceCatalog.build)")
        L.append("机型表: \(tableLine)")
        L.append("偏移表: \(offsetsLine)")
        L.append("RemoteCall: \(rcLine)")
        L.append("自动偏移: \(autoLine)")
        L.append("缓存: \(cacheLine)")
        L.append("状态: \(tip) | ready=\(ready)")
        for c in checks { L.append("\(c.ok ? "✅" : "❌") \(c.title) — \(c.detail)") }
        L.append("-- 安全退出 [exit] --")
        L.append(exitLine.isEmpty ? "（无）" : exitLine)
        L.append("-- 读取 [rd] --")
        L.append("reader: state=\(reader.state) boxes=\(reader.boxes.count) fps=\(String(format: "%.1f", reader.fps)) line=\(reader.line) \(reader.statLine)")
        L.append(contentsOf: reader.log)
        L.append("-- [ov] 内核/RemoteCall 日志（tail） --")
        do {
            var buf = [CChar](repeating: 0, count: 60000)
            let n = vk_log_capture_tail(&buf, Int32(buf.count))
            if n > 0 { L.append(String(cString: buf)) } else { L.append("（空）") }
        }
        L.append("-- 保活 [ka] --")
        L.append(contentsOf: VKKeepAlive.shared.logLines)
        L.append("-- 内核 --")
        L.append("last_rc=\(vk_last_rc()) step=\(String(cString: vk_last_step())) status=\(String(cString: vk_status_text()))")
        return L.joined(separator: "\n")
    }
}
