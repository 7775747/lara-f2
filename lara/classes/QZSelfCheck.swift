//
//  QZSelfCheck.swift
//  Van-内核 —— 自检 + 自动选路 + 上次失败记忆 + 全量机型表
//
//  框架：
//   - 每个功能一个 QZFeature，下面按优先级放多个 QZCandidate（A / B …）
//   - 每个候选带 selfcheck（✅/❌/❓，不靠“崩了才知道”）
//   - 启动 & 点击前跑自检，只有 ✅ 的候选才执行；A 不通自动换 B；全不通就如实报“没执行”
//   - 动作前把「要试 X」写盘（UserDefaults）；重启后发现上次崩在 X → 自动跳过 X
//

import Foundation
import Combine
import Darwin

// MARK: - 自检判定

enum QZVerdict {
    case ok(String)
    case fail(String)
    case unknown(String)

    var isOK: Bool { if case .ok = self { return true }; return false }
    var isFail: Bool { if case .fail = self { return true }; return false }
    var symbol: String {
        switch self {
        case .ok: return "✅"
        case .fail: return "❌"
        case .unknown: return "❓"
        }
    }
    var text: String {
        switch self {
        case .ok(let s): return s
        case .fail(let s): return s
        case .unknown(let s): return s
        }
    }
}

// MARK: - 机型表（Terminus / Cyanide device_profiles 全量打包）

final class QZDeviceCatalog {
    static let shared = QZDeviceCatalog()
    struct Entry {
        let machine: String
        let build: String
        let file: String
        let source: String
        let status: String
        let planSupported: Bool
        let staticKernelBase: String
    }

    private(set) var loaded = false
    private(set) var files: [String: String] = [:]
    private(set) var matched: Entry?
    private(set) var matchError: String?

    static var machine: String {
        let s = qzSysctlString("hw.machine")
        return s.isEmpty ? "iPhone" : s
    }
    static var build: String {
        let s = qzSysctlString("kern.osversion")
        return s.isEmpty ? "?" : s
    }

    func load() {
        if loaded { return }
        loaded = true
        files = [:]
        guard let rp = Bundle.main.resourcePath else { return }
        let dir = (rp as NSString).appendingPathComponent("terminus_device_profiles")
        let names = (try? FileManager.default.contentsOfDirectory(atPath: dir)) ?? []
        for n in names where n.hasSuffix(".json") {
            let key = String(n.dropLast(5)).lowercased()
            files[key] = n
        }
    }

    @discardableResult
    func matchCurrent() -> Entry? {
        load()
        matched = nil
        matchError = nil
        let m = Self.machine.lowercased()
        let b = Self.build.lowercased()
        let key = "\(m)-\(b)"
        guard let f = files[key], let rp = Bundle.main.resourcePath else {
            matchError = "机型表未收录 \(Self.machine) / \(Self.build)（包内共 \(files.count) 份）"
            return nil
        }
        let dir = (rp as NSString).appendingPathComponent("terminus_device_profiles")
        let full = (dir as NSString).appendingPathComponent(f)
        var status = ""
        var plan = false
        var kbase = ""
        if let data = try? Data(contentsOf: URL(fileURLWithPath: full)) {
            if let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] {
                status = (obj["status"] as? String) ?? ""
                if let pl = obj["terminus_plan"] as? [String: Any] {
                    plan = (pl["plan_supported"] as? Bool) ?? false
                }
                if let ad = obj["addresses"] as? [String: Any] {
                    kbase = (ad["static_kernel_base"] as? String) ?? ""
                }
            }
        }
        let e = Entry(machine: Self.machine, build: Self.build, file: f,
                      source: "Terminus/Cyanide device_profiles",
                      status: status, planSupported: plan,
                      staticKernelBase: kbase)
        matched = e
        return e
    }
}

// MARK: - 功能注册表 / 自检 / 自动选路 / 上次失败记忆

struct QZCandidate {
    let id: String
    let title: String
    let selfcheck: () -> QZVerdict
    let run: () -> Bool
}

final class QZFeature {
    let id: String
    let title: String
    let candidates: [QZCandidate]
    init(id: String, title: String, candidates: [QZCandidate]) {
        self.id = id
        self.title = title
        self.candidates = candidates
    }
}

final class QZRegistry: ObservableObject {
    static let shared = QZRegistry()

    @Published var verdicts: [String: QZVerdict] = [:]
    @Published var featureVerdicts: [String: QZVerdict] = [:]
    @Published var skipIds: [String] = []
    @Published var history: [String] = []
    @Published var lastNote: String = ""

    private(set) var features: [QZFeature] = []
    private let kAttempt = "qz.attempt.current"
    private let kSkip = "qz.skip.ids"
    private let kHistory = "qz.fail.history"
    private let kSeeded = "qz.skip.seeded.v1"

    private func publish(_ body: @escaping () -> Void) {
        if Thread.isMainThread { body() } else { DispatchQueue.main.async(execute: body) }
    }

    static func stamp() -> String {
        let f = DateFormatter()
        f.dateFormat = "MM-dd HH:mm:ss"
        return f.string(from: Date())
    }

    // 启动时调用：上次「要试 X」没清掉 = 上次崩在 X → 自动跳过 X
    func recoverFromLastRun() {
        let d = UserDefaults.standard
        var sk = d.stringArray(forKey: kSkip) ?? []
        var hist = d.stringArray(forKey: kHistory) ?? []
        if let att = d.string(forKey: kAttempt), !att.isEmpty {
            if !sk.contains(att) { sk.append(att) }
            hist.append("\(Self.stamp()) 上次崩在 \(att) → 已自动跳过")
            d.removeObject(forKey: kAttempt)
        }
        if !d.bool(forKey: kSeeded) {
            d.set(true, forKey: kSeeded)
            if !sk.contains("remotecall.rcinit_taskrop") {
                sk.append("remotecall.rcinit_taskrop")
                hist.append("\(Self.stamp()) 预设跳过 remotecall.rcinit_taskrop（6.9.69 实测：24A446 上 rcinit 立刻重启）")
            }
        }
        if hist.count > 40 { hist = Array(hist.suffix(40)) }
        d.set(sk, forKey: kSkip)
        d.set(hist, forKey: kHistory)
        d.synchronize()
        publish {
            self.skipIds = sk
            self.history = hist
        }
    }

    func register(_ f: QZFeature) {
        if features.contains(where: { $0.id == f.id }) { return }
        features.append(f)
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

    func clearSkips() {
        let d = UserDefaults.standard
        d.set([String](), forKey: kSkip)
        d.removeObject(forKey: kAttempt)
        d.synchronize()
        publish { self.skipIds = [] }
    }

    // 便宜自检（不发远程调用）：每个候选给出 ✅/❌/❓
    func selfcheckAll() {
        let sk = Set(skipIds)
        var vs: [String: QZVerdict] = [:]
        var fv: [String: QZVerdict] = [:]
        for f in features {
            var best: QZVerdict? = nil
            var firstFail: QZVerdict? = nil
            for c in f.candidates {
                if sk.contains(c.id) {
                    vs[c.id] = .fail("已跳过：上次在这崩过（点「清除跳过记录」可解封）")
                    continue
                }
                let v = c.selfcheck()
                vs[c.id] = v
                if v.isOK {
                    if best == nil || !(best!.isOK) { best = v }
                } else if best == nil {
                    if case .unknown = v { best = v }
                    else if firstFail == nil { firstFail = v }
                }
            }
            fv[f.id] = best ?? firstFail ?? .fail("没有候选")
        }
        publish {
            self.verdicts = vs
            self.featureVerdicts = fv
        }
    }

    // 按优先级选候选执行：先自检 → ✅ 才跑 → 失败换下一个 → 全不行如实报
    @discardableResult
    func run(featureID: String) -> (Bool, String) {
        guard let f = features.first(where: { $0.id == featureID }) else {
            return (false, "未注册的功能 \(featureID)")
        }
        let sk = Set(skipIds)
        var reasons: [String] = []
        for c in f.candidates {
            if sk.contains(c.id) {
                reasons.append("\(c.title)：已跳过（上次崩过）")
                continue
            }
            let v = c.selfcheck()
            publish { self.verdicts[c.id] = v }
            switch v {
            case .fail(let s):
                reasons.append("\(c.title) ❌ \(s)")
                continue
            case .unknown(let s):
                reasons.append("\(c.title) ❓ \(s)")
                continue
            case .ok:
                break
            }
            beginAttempt(c.id)
            let ok = c.run()
            endAttempt()
            let after: QZVerdict = ok ? .ok("执行成功") : .fail("执行失败")
            publish {
                self.verdicts[c.id] = after
                self.featureVerdicts[f.id] = after
            }
            if ok { return (true, "\(c.title)：成功") }
            reasons.append("\(c.title)：执行失败")
        }
        let msg = "没有可用路径，未执行：" + reasons.joined(separator: "；")
        publish { self.featureVerdicts[f.id] = .fail(msg) }
        return (false, msg)
    }
}

// MARK: - Duo 远程调用探针（6.9.42–44 已验证路径，tx_duo_getpid）

final class QZDuoProbe: ObservableObject {
    static let shared = QZDuoProbe()
    @Published var verdict: QZVerdict = .unknown("尚未检测（点 ① Duo 自检）")
    @Published var pid: Int32 = 0
    @Published var overlayRunning = false

    func reset() {
        let body = {
            self.verdict = .unknown("尚未检测（点 ① Duo 自检）")
            self.pid = 0
            self.overlayRunning = false
        }
        if Thread.isMainThread { body() } else { DispatchQueue.main.async(execute: body) }
    }

    // 同步执行 tx_duo_getpid（调用方在后台线程）
    func runProbe() -> Bool {
        let r = qz_duo_selfcheck()
        if r > 0 {
            pid = Int32(r)
            let v = QZVerdict.ok("Duo 远程调用 OK：SpringBoard getpid=\(r)")
            DispatchQueue.main.async { self.verdict = v }
            return true
        }
        let v = QZVerdict.fail("Duo 远程调用失败 rc=\(r)（看日志 RC DUO / [rcx] 行）")
        DispatchQueue.main.async { self.verdict = v }
        return false
    }

    // 发起 Duo 悬浮窗（qz_term_overlay_run 会阻塞到 60s 或收到停止标志，放后台）
    func startOverlay() -> Bool {
        if overlayRunning { return true }
        qz_set_ov_stop(0)
        overlayRunning = true
        DispatchQueue.global(qos: .userInitiated).async {
            let r = qz_term_overlay_run()
            DispatchQueue.main.async {
                self.overlayRunning = false
                print("[qzprobe] overlay run returned \(r)")
            }
        }
        return true
    }

    func stopOverlay() {
        qz_set_ov_stop(1)
    }
}

// MARK: - 内置功能注册表

extension QZRegistry {
    func registerBuiltins() {
        if !features.isEmpty { return }

        register(QZFeature(id: "device_table",
            title: "机型表（Terminus/Cyanide 全量 device_profiles）",
            candidates: [
            QZCandidate(id: "device_table.bundled",
                title: "machine + build 自动选表",
                selfcheck: {
                    if let e = QZDeviceCatalog.shared.matchCurrent() {
                        return .ok("\(e.machine) / \(e.build) → \(e.file) plan=\(e.planSupported ? "支持" : "未验证") base=\(e.staticKernelBase)")
                    }
                    return .fail(QZDeviceCatalog.shared.matchError ?? "机型表未匹配")
                },
                run: { QZDeviceCatalog.shared.matchCurrent() != nil })
        ]))

        register(QZFeature(id: "offsets",
            title: "offsets 表（lara 签名 profile）",
            candidates: [
            QZCandidate(id: "offsets.lara_signed",
                title: "签名 profile 已加载",
                selfcheck: {
                    if lara_profile_ready() {
                        return .ok("已就绪：\(QZSupportIndex.localSummary())")
                    }
                    return .fail("未就绪（机型不在 lara profile 表里，或还没注入内核）")
                },
                run: { lara_profile_ready() })
        ]))

        register(QZFeature(id: "kernel",
            title: "内核读写（libkrw / ANE F2）",
            candidates: [
            QZCandidate(id: "kernel.libkrw",
                title: "ds_is_ready + kernel base 校验",
                selfcheck: {
                    if !ds_is_ready() { return .fail("未注入内核（先点 ⓪）") }
                    let base = ds_get_kernel_base()
                    if base == 0 { return .fail("ds_is_ready 但 kernel base=0") }
                    return .ok("已就绪 kernel base=0x\(String(base, radix: 16))")
                },
                run: { ds_is_ready() && ds_get_kernel_base() != 0 })
        ]))

        register(QZFeature(id: "target",
            title: "SpringBoard / Duo layout 解析",
            candidates: [
            QZCandidate(id: "target.demo_layout",
                title: "RCDemoResolveTarget + PID 校验",
                selfcheck: {
                    if !ds_is_ready() { return .fail("内核未就绪") }
                    let r = qz_target_layout_check()
                    if r > 0 { return .ok("layout OK，SpringBoard pid=\(r)") }
                    return .fail("目标解析失败 rc=\(r)")
                },
                run: { qz_target_layout_check() > 0 })
        ]))

        register(QZFeature(id: "remotecall",
            title: "SpringBoard 远程会话（Duo / Terminus Demo 路径）",
            candidates: [
            QZCandidate(id: "remotecall.duo_nonmain",
                title: "Duo 非主线程（targetNonMain 第二个线程）",
                selfcheck: { .fail("Cyanide beta-7 注释 + krw-tweak-poc 实测：非主线程路径止于 post-wake trigger，已禁用；自动走 B（主线程 + live main-loop pump）") },
                run: { false }),
            QZCandidate(id: "remotecall.duo",
                title: "Duo：tx_duo_getpid（主线程 + live pump，6.9.42–44 已验证）",
                selfcheck: {
                    if !ds_is_ready() { return .fail("内核未就绪") }
                    let v = QZDuoProbe.shared.verdict
                    if v.isOK || v.isFail { return v }
                    return .ok("尚未实测：点一下用 tx_duo_getpid 现场自检")
                },
                run: { QZDuoProbe.shared.runProbe() }),
            QZCandidate(id: "remotecall.rcinit_taskrop",
                title: "TaskRop rcinit 会话（致命，已禁用）",
                selfcheck: { .fail("6.9.69 实测：24A446 上 rcinit 立刻重启，永久禁用") },
                run: { false })
        ]))

        register(QZFeature(id: "overlay",
            title: "悬浮窗画框（RCDuoRunOverlay）",
            candidates: [
            QZCandidate(id: "overlay.duo",
                title: "Duo 悬浮窗 + KVC setFrame 每帧",
                selfcheck: {
                    if !ds_is_ready() { return .fail("内核未就绪") }
                    let v = QZDuoProbe.shared.verdict
                    if v.isOK { return .ok("Duo 会话已通过自检（pid=\(QZDuoProbe.shared.pid)）") }
                    if v.isFail { return .fail("Duo 会话不可用：\(v.text)") }
                    return .fail("先跑 ① Duo 远程调用自检")
                },
                run: { QZDuoProbe.shared.startOverlay() }),
            QZCandidate(id: "overlay.quickloader",
                title: "QuickLoader JS（依赖 rcinit 会话）",
                selfcheck: { .fail("依赖 rcinit 会话，24A446 已禁用") },
                run: { false })
        ]))
    }
}
