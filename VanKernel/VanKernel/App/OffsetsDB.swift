//
//  OffsetsDB.swift
//  Van-内核 v1.0.10 —— ios-offsets-db（Koekenpan333/ios-offsets-db）27.x 全量偏移表
//  包内自带 1557 份（gzip），按 machine+build 查表；支持联网更新（多来源按序回退）
//

import Foundation

struct VKOffsetsEntry {
    let machine: String
    let build: String
    let version: String
    let file: String
    let offsets: Int
    let generatedAt: String
    let kernelUUID: String
    let darwin: String
}

/// gzip 解压（vk_gunzip，zlib）
func vkGunzipData(_ d: Data) -> Data? {
    var cap = 1 << 20
    while cap <= (1 << 26) {
        var out = Data(count: cap)
        var n: Int = 0
        let rc = out.withUnsafeMutableBytes { (dst: UnsafeMutableRawBufferPointer) -> Int32 in
            d.withUnsafeBytes { (src: UnsafeRawBufferPointer) -> Int32 in
                vk_gunzip(src.baseAddress, src.count, dst.baseAddress, dst.count, &n)
            }
        }
        if rc == 0, n > 0 { return out.prefix(n) }
        cap <<= 1
    }
    return nil
}

final class VKOffsetsDB {
    static let shared = VKOffsetsDB()

    private(set) var loaded = false
    private var index: [String: [String: Any]] = [:]
    private(set) var bundleCount = 0

    private var remoteDir: URL {
        let c = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        return c.appendingPathComponent("offsets_db_remote", isDirectory: true)
    }

    static func key(machine: String, build: String) -> String {
        "\(machine.lowercased())-\(build.lowercased())"
    }

    func load() {
        if loaded { return }
        loaded = true
        guard let rp = Bundle.main.resourcePath else { return }
        let p = (rp as NSString).appendingPathComponent("offsets_db/index.json")
        guard let d = try? Data(contentsOf: URL(fileURLWithPath: p)),
              let o = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any],
              let e = o["entries"] as? [String: [String: Any]] else { return }
        index = e
        bundleCount = index.count
    }

    func match(machine: String, build: String) -> VKOffsetsEntry? {
        load()
        let k = Self.key(machine: machine, build: build)
        guard let e = index[k] else { return nil }
        return VKOffsetsEntry(machine: machine, build: build,
                              version: (e["version"] as? String) ?? "?",
                              file: (e["file"] as? String) ?? "\(k).json.gz",
                              offsets: (e["offsets"] as? Int) ?? 0,
                              generatedAt: (e["generated_at"] as? String) ?? "",
                              kernelUUID: (e["kernel_uuid"] as? String) ?? "",
                              darwin: (e["darwin"] as? String) ?? "")
    }

    // MARK: - 取值

    private func parseOffsets(_ data: Data) -> [String: UInt64]? {
        guard let o = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let arr = o["offsets"] as? [[String: Any]], arr.count >= 50 else { return nil }
        var out: [String: UInt64] = [:]
        for e in arr {
            if let n = e["name"] as? String, let v = (e["value"] as? NSNumber)?.uint64Value {
                out[n] = v
            }
        }
        return out.isEmpty ? nil : out
    }

    private func gunzip(_ d: Data) -> Data? { vkGunzipData(d) }

    func remoteFile(machine: String, build: String) -> URL {
        let k = Self.key(machine: machine, build: build)
        return remoteDir.appendingPathComponent(k + ".json")
    }

    /// 远端缓存的表（若存在且有效）
    func loadRemoteValues(machine: String, build: String) -> [String: UInt64]? {
        let f = remoteFile(machine: machine, build: build)
        guard let d = try? Data(contentsOf: f) else { return nil }
        return parseOffsets(d)
    }

    /// 包内 gz 表
    func loadBundledValues(machine: String, build: String) -> [String: UInt64]? {
        guard let rp = Bundle.main.resourcePath else { return nil }
        let k = Self.key(machine: machine, build: build)
        let p = (rp as NSString).appendingPathComponent("offsets_db/\(k).json.gz")
        guard let gz = try? Data(contentsOf: URL(fileURLWithPath: p)),
              let raw = gunzip(gz) else { return nil }
        return parseOffsets(raw)
    }

    /// 有效表：远端缓存优先（联网拿到的覆盖本地），否则包内
    func effectiveValues(machine: String, build: String) -> (values: [String: UInt64], source: String)? {
        if let v = loadRemoteValues(machine: machine, build: build) { return (v, "远端表") }
        if let v = loadBundledValues(machine: machine, build: build) { return (v, "包内表") }
        return nil
    }

    /// 把表写进内核偏移全局量（off_<name>）；返回 (命中数, 未命中数)
    @discardableResult
    func apply(_ values: [String: UInt64]) -> (applied: Int, missing: Int) {
        var applied = 0, missing = 0
        for (n, v) in values {
            var old: UInt32 = 0
            if vk_offset_set("off_" + n, v, &old) != 0 { applied += 1 } else { missing += 1 }
        }
        return (applied, missing)
    }

    // MARK: - 联网更新（多来源按序回退）

    private func httpGet(_ url: String, rawAccept: Bool, timeout: TimeInterval) -> Data? {
        guard let u = URL(string: url) else { return nil }
        var req = URLRequest(url: u)
        req.timeoutInterval = timeout
        if rawAccept { req.setValue("application/vnd.github.raw", forHTTPHeaderField: "Accept") }
        req.setValue("VanKernel/1.0", forHTTPHeaderField: "User-Agent")
        let sem = DispatchSemaphore(value: 0)
        var out: Data?
        URLSession.shared.dataTask(with: req) { d, resp, _ in
            if let h = resp as? HTTPURLResponse, h.statusCode == 200 { out = d }
            sem.signal()
        }.resume()
        _ = sem.wait(timeout: .now() + timeout + 2)
        return out
    }

    private func validTable(_ d: Data, machine: String, build: String) -> Bool {
        guard let o = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] else { return false }
        if let dev = o["device"] as? String, dev.lowercased() != machine.lowercased() { return false }
        if let b = o["build"] as? String, b.lowercased() != build.lowercased() { return false }
        return parseOffsets(d) != nil
    }

    /// 按序回退：我们自己的 profiles 服务 → GitHub API 列目录 → jsDelivr → ghproxy → raw.githubusercontent
    func refresh(machine: String, build: String, version: String?,
                 completion: @escaping (Bool, String) -> Void) {
        DispatchQueue.global(qos: .utility).async {
            let m = machine.lowercased()
            let dev = machine.replacingOccurrences(of: ",", with: "_")
            let b = build
            var c: [(String, String, Bool)] = []   // (name, url, rawAccept)
            c.append(("lara-f2-profiles", "https://lara-f2-profiles.pages.dev/v1/offsets-db/\(m)-\(b.lowercased()).json", false))
            c.append(("lara-f2-profiles", "https://lara-f2-profiles.pages.dev/v1/offsets-db/\(m)_\(b.lowercased()).json", false))
            c.append(("api.github.com", "https://api.github.com/repos/Koekenpan333/ios-offsets-db/contents/data/builds/\(dev)", false))
            if let v = version {
                c.append(("jsdelivr", "https://cdn.jsdelivr.net/gh/Koekenpan333/ios-offsets-db@main/data/builds/\(dev)/\(v)_\(b).json", false))
                c.append(("ghproxy", "https://ghproxy.net/https://raw.githubusercontent.com/Koekenpan333/ios-offsets-db/main/data/builds/\(dev)/\(v)_\(b).json", false))
                c.append(("raw.github", "https://raw.githubusercontent.com/Koekenpan333/ios-offsets-db/main/data/builds/\(dev)/\(v)_\(b).json", false))
            }
            for (name, url, raw) in c {
                var d = self.httpGet(url, rawAccept: raw, timeout: 12)
                // GitHub API 列目录：挑出 <version>_<build>.json，再用 contents(raw) 取内容
                if d != nil, name == "api.github.com",
                   let arr = (try? JSONSerialization.jsonObject(with: d!)) as? [[String: Any]] {
                    var pick: String? = nil
                    for e in arr {
                        if let n = e["name"] as? String, n.hasSuffix("_\(b).json"), n.hasPrefix("27.") {
                            if pick == nil { pick = n }
                            if let v = version, n.hasPrefix(v + "_") { pick = n; break }
                        }
                    }
                    if let f = pick {
                        let api = "https://api.github.com/repos/Koekenpan333/ios-offsets-db/contents/data/builds/\(dev)/\(f)"
                        if let dd = self.httpGet(api, rawAccept: true, timeout: 15), self.validTable(dd, machine: machine, build: build) {
                            d = dd
                        } else { d = nil }
                    } else { d = nil }
                }
                guard let data = d, self.validTable(data, machine: machine, build: build) else { continue }
                do {
                    try FileManager.default.createDirectory(at: self.remoteDir, withIntermediateDirectories: true)
                    try data.write(to: self.remoteFile(machine: machine, build: build), options: .atomic)
                    let n = self.parseOffsets(data)?.count ?? 0
                    DispatchQueue.main.async { completion(true, "已更新：\(name) · \(n) 条（覆盖包内表）") }
                    return
                } catch { continue }
            }
            DispatchQueue.main.async { completion(false, "联网更新失败（全部来源不可用/无此机型），继续用包内表") }
        }
    }
}
