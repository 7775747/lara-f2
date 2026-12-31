//
//  RemoteCallProfiles.swift
//  Van-内核 v1.0.10 —— L1ght RemoteCall 按 machine+build 偏移表（含 va_layout 参数）
//  来源：jaycetheog081-ux/L1ght RemoteCall/device_profiles/remotecall_profiles.json
//  （1507 条 iphone19,2-24a446 runtime-validated；只保留 machine/build/version/remotecall/va_layout）
//

import Foundation

struct VKRemoteCallEntry {
    let machine: String
    let build: String
    let version: String
    let offsets: [String: UInt64]
    let vaBits: Int
    let tagMask: UInt64
    let vaMask: UInt64
    let signBit: UInt64
    let signExtendMask: UInt64
    let preserveTag: Bool
    let topByteTag: Bool
}

final class VKRemoteCallProfiles {
    static let shared = VKRemoteCallProfiles()
    private(set) var loaded = false
    private(set) var count = 0
    private var profiles: [String: [String: Any]] = [:]

    func load() {
        if loaded { return }
        loaded = true
        guard let rp = Bundle.main.resourcePath else { return }
        let p = (rp as NSString).appendingPathComponent("remotecall_profiles/remotecall_profiles.json.gz")
        guard let gz = try? Data(contentsOf: URL(fileURLWithPath: p)),
              let raw = vkGunzipData(gz),
              let o = (try? JSONSerialization.jsonObject(with: raw)) as? [String: Any],
              let p = o["profiles"] as? [String: [String: Any]] else { return }
        profiles = p
        count = p.count
    }

    static func key(machine: String, build: String) -> String {
        "\(machine.lowercased())|\(build.lowercased())"
    }

    func match(machine: String, build: String) -> VKRemoteCallEntry? {
        load()
        guard let e = profiles[Self.key(machine: machine, build: build)] else { return nil }
        var offs: [String: UInt64] = [:]
        if let o = e["o"] as? [String: Any] {
            for (k, v) in o {
                if let n = v as? NSNumber { offs[k] = n.uint64Value }
            }
        }
        let va = (e["va"] as? [String: Any]) ?? [:]
        func u64(_ k: String) -> UInt64 { (va[k] as? NSNumber)?.uint64Value ?? 0 }
        return VKRemoteCallEntry(
            machine: (e["m"] as? String) ?? machine,
            build: (e["b"] as? String) ?? build,
            version: (e["v"] as? String) ?? "?",
            offsets: offs,
            vaBits: (va["bits"] as? NSNumber)?.intValue ?? 42,
            tagMask: u64("tag_mask"),
            vaMask: u64("va_mask"),
            signBit: u64("sign_bit"),
            signExtendMask: u64("sign_extend_mask"),
            preserveTag: (va["preserve_tag"] as? Bool) ?? true,
            topByteTag: (va["top_byte_tag"] as? Bool) ?? true)
    }

    /// L1ght 的 remotecall 键名 → 我们的 off_* 全局量名（同名时用 "off_"+name）
    private static let rename: [String: String] = [
        "proc_ro": "off_proc_p_proc_ro",
        "proc_ro_pr_task": "off_proc_ro_pr_task",
        "proc_ro_ucred": "off_proc_ro_p_ucred",
        "label_amfi": "off_label_l_perpolicy_amfi",
        "label_sandbox": "off_label_l_perpolicy_sandbox",
        "proc_pid": "off_proc_p_pid",
        "proc_flag": "off_proc_p_flag",
        "proc_textvp": "off_proc_p_textvp",
        "proc_fd": "off_proc_p_fd",
        "proc_name": "off_proc_p_name",
        "task_exc_guard": "off_task_task_exc_guard",
        "sizeof_ipc_entry": "sizeof_ipc_entry",
    ]

    /// 写进内核偏移全局量；返回 (命中, 未命中)
    @discardableResult
    func apply(_ e: VKRemoteCallEntry) -> (applied: Int, missing: Int) {
        var applied = 0, missing = 0
        for (k, v) in e.offsets {
            let name = Self.rename[k] ?? ("off_" + k)
            var old: UInt32 = 0
            if vk_offset_set(name, v, &old) != 0 { applied += 1 } else { missing += 1 }
        }
        return (applied, missing)
    }
}
