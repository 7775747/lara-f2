//
//  DeviceCatalog.swift
//  Van-内核 v1.0.10 —— 全机型表（Terminus/Cyanide device_profiles，565 份内置）
//

import Foundation
import Darwin

final class VKDeviceCatalog {
    static let shared = VKDeviceCatalog()

    struct Entry {
        let machine: String
        let build: String
        let file: String
        let status: String
        let planSupported: Bool
        let staticKernelBase: String
    }

    private(set) var loaded = false
    private(set) var files: [String: String] = [:]
    private(set) var matched: Entry?
    private(set) var matchError: String?

    static var machine: String { sysctlString("hw.machine", fallback: "iPhone") }
    static var build: String { sysctlString("kern.osversion", fallback: "?") }

    private static func sysctlString(_ name: String, fallback: String) -> String {
        var sz = 0
        guard sysctlbyname(name, nil, &sz, nil, 0) == 0, sz > 0 else { return fallback }
        var b = [CChar](repeating: 0, count: sz + 1)
        guard sysctlbyname(name, &b, &sz, nil, 0) == 0 else { return fallback }
        let s = String(cString: b)
        return s.isEmpty ? fallback : s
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
                      status: status, planSupported: plan, staticKernelBase: kbase)
        matched = e
        return e
    }
}
