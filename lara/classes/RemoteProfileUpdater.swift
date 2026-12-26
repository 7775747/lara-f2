//
//  RemoteProfileUpdater.swift
//  lara
//
//  Signed remote offsets profile distribution:
//  - bundled JSON is always loaded first by offsets_profile.m
//  - async fetch https://lara-f2.pages.dev/v1/profile/<machine>/<build>.json
//    with raw-GitHub signed fallback when the Worker is unavailable
//  - Ed25519 signature verified with the embedded key (CryptoKit)
//  - ETag/If-None-Match + cache in Library/Caches/offsets_profiles
//  - cache is applied on the next offsets_init/restart; invalid/unsigned
//    profiles are rejected and never overwrite the cache
//

import Foundation
import CryptoKit

@_cdecl("lara_swift_ed25519_verify")
public func lara_swift_ed25519_verify(_ pub: UnsafePointer<UInt8>,
                                      _ msg: UnsafePointer<UInt8>,
                                      _ msgLen: Int,
                                      _ sig: UnsafePointer<UInt8>,
                                      _ sigLen: Int) -> Bool {
    guard sigLen == 64 else { return false }
    let keyData = Data(bytes: pub, count: 32)
    guard let key = try? Curve25519.Signing.PublicKey(rawRepresentation: keyData) else { return false }
    let signature = Data(bytes: sig, count: sigLen)
    let message = Data(bytes: msg, count: msgLen)
    return key.isValidSignature(signature, for: message)
}

final class RemoteProfileUpdater {
    static let shared = RemoteProfileUpdater()

    static let primaryBase = "https://lara-f2.pages.dev/v1"
    static let rawFallbackBase = "https://raw.githubusercontent.com/Ping-2o/lara-f2/main/lara/remote_profiles"
    static let rawSignedBase = "https://raw.githubusercontent.com/Ping-2o/ios-offsets-db/main/profiles/lara"
    static let rawUnsignedBase = "https://raw.githubusercontent.com/Ping-2o/lara-f2/main/lara/offsets_profiles"

    private let session: URLSession

    private init() {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = 8
        cfg.timeoutIntervalForResource = 15
        cfg.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        cfg.urlCache = nil
        cfg.httpAdditionalHeaders = ["User-Agent": "lara/0.2"]
        session = URLSession(configuration: cfg)
    }

    // MARK: - C bridge helpers

    private func currentIdentity() -> (machine: String, build: String, uuid: String) {
        let m = String(cString: lara_profile_current_machine())
        let b = String(cString: lara_profile_current_build())
        let u = String(cString: lara_profile_current_kernel_uuid())
        return (m, b, u)
    }

    private func cachePaths(machine: String, build: String) -> (profile: URL, etag: URL, source: URL) {
        let p: String = machine.withCString { m in
            build.withCString { b in
                String(cString: lara_profile_cached_path(m, b))
            }
        }
        let prof = URL(fileURLWithPath: p)
        let dir = prof.deletingLastPathComponent()
        let etag = dir.appendingPathComponent("\(machine)-\(build).etag")
        let source = dir.appendingPathComponent("\(machine)-\(build).source")
        return (prof, etag, source)
    }

    private func verifySigned(_ data: Data, machine: String, build: String, apply: Bool = false) -> (Bool, String) {
        var err = [CChar](repeating: 0, count: 256)
        let ok: Bool = data.withUnsafeBytes { raw in
            let ptr = raw.bindMemory(to: UInt8.self).baseAddress
            return err.withUnsafeMutableBufferPointer { eb in
                machine.withCString { m in
                    build.withCString { b in
                        lara_profile_verify_signed_bytes(ptr, raw.count, m, b, apply,
                                                         eb.baseAddress, eb.count)
                    }
                }
            }
        }
        let e = String(cString: err)
        return (ok, e)
    }

    private func verifyCached(machine: String, build: String) -> (Bool, String) {
        var err = [CChar](repeating: 0, count: 256)
        let ok: Bool = err.withUnsafeMutableBufferPointer { eb in
            machine.withCString { m in
                build.withCString { b in
                    lara_profile_load_cached_signed(m, b, false, eb.baseAddress, eb.count)
                }
            }
        }
        return (ok, String(cString: err))
    }

    private func encodedPathSegment(_ s: String) -> String {
        var allowed = CharacterSet.urlPathAllowed
        allowed.remove(charactersIn: "/")
        return s.addingPercentEncoding(withAllowedCharacters: allowed) ?? s
    }

    private func profileURLs(machine: String, build: String, mode: String) -> [String] {
        let m = encodedPathSegment(machine)
        let b = encodedPathSegment(build)
        let lower = "\(machine.lowercased())-\(build.lowercased()).signed.json"
        if mode == "offline" {
            return ["http://127.0.0.1:9/v1/profile/\(m)/\(b).json"]
        }
        if mode == "bad" {
            let unsigned = "\(Self.rawUnsignedBase)/\(machine.lowercased())-\(build.lowercased()).json"
            return [unsigned]
        }
        if mode == "raw" {
            return [
                "\(Self.rawSignedBase)/\(machine.lowercased())-\(build.lowercased()).json",
                "\(Self.rawFallbackBase)/\(lower)"
            ]
        }
        return [
            "\(Self.primaryBase)/profile/\(m)/\(b).json",
            "\(Self.rawSignedBase)/\(machine.lowercased())-\(build.lowercased()).json",
            "\(Self.rawFallbackBase)/\(lower)"
        ]
    }

    // MARK: - HTTP

    private struct FetchResult {
        let status: Int
        let data: Data?
        let etag: String?
        let error: String
    }

    private func fetchOnce(urlString: String, etag: String?, timeout: TimeInterval) -> FetchResult {
        guard let url = URL(string: urlString) else {
            return FetchResult(status: 0, data: nil, etag: nil, error: "bad-url")
        }
        var req = URLRequest(url: url)
        req.timeoutInterval = timeout
        req.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        if let e = etag, !e.isEmpty {
            req.setValue(e, forHTTPHeaderField: "If-None-Match")
        }
        let sem = DispatchSemaphore(value: 0)
        var result = FetchResult(status: 0, data: nil, etag: nil, error: "no-response")
        let task = session.dataTask(with: req) { data, response, error in
            defer { sem.signal() }
            if let error = error {
                result = FetchResult(status: 0, data: nil, etag: nil, error: error.localizedDescription)
                return
            }
            guard let http = response as? HTTPURLResponse else {
                result = FetchResult(status: 0, data: nil, etag: nil, error: "not-http")
                return
            }
            let et = http.value(forHTTPHeaderField: "ETag")
            result = FetchResult(status: http.statusCode, data: data, etag: et, error: "")
        }
        task.resume()
        if sem.wait(timeout: .now() + timeout + 2) == .timedOut {
            task.cancel()
            return FetchResult(status: 0, data: nil, etag: nil, error: "timeout")
        }
        return result
    }

    private func fetchWithBackoff(urlString: String, etag: String?, timeout: TimeInterval) -> FetchResult {
        var last = fetchOnce(urlString: urlString, etag: etag, timeout: timeout)
        if last.status != 0 { return last }
        // one retry with short backoff on transport errors/timeouts
        Thread.sleep(forTimeInterval: 1.0)
        last = fetchOnce(urlString: urlString, etag: etag, timeout: timeout)
        if last.status != 0 { return last }
        Thread.sleep(forTimeInterval: 2.0)
        return fetchOnce(urlString: urlString, etag: etag, timeout: timeout)
    }

    // MARK: - Index

    private func fetchIndex(mode: String) -> String {
        if mode == "offline" { return "index-offline" }
        let urls = [
            "\(Self.primaryBase)/index.json",
            "https://raw.githubusercontent.com/Ping-2o/ios-offsets-db/main/profiles/index.json"
        ]
        for u in urls {
            let r = fetchOnce(urlString: u, etag: nil, timeout: 5)
            if r.status == 200, let d = r.data,
               let obj = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
               let builds = obj["builds"] as? [Any] {
                print("[remote] index url=\(u) status=200 builds=\(builds.count)")
                fflush(stdout)
                return "index-ok:\(builds.count)"
            }
        }
        print("[remote] index unavailable (optional)")
        fflush(stdout)
        return "index-unavailable"
    }

    // MARK: - Main update

    @discardableResult
    private func runUpdate(mode: String) -> (ok: Bool, status: String) {
        let (machine, build, uuid) = currentIdentity()
        let lower = "\(machine.lowercased())-\(build.lowercased())"
        print("[remote] start mode=\(mode) machine=\(machine) build=\(build) kernel_uuid=\(uuid) key=\(String(cString: lara_profile_pubkey_fpr()))")
        fflush(stdout)

        _ = fetchIndex(mode: mode)

        let paths = cachePaths(machine: machine, build: build)
        var cachedEtag = ""
        if let s = try? String(contentsOf: paths.etag, encoding: .utf8) {
            cachedEtag = s.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        let urls = profileURLs(machine: machine, build: build, mode: mode)
        var lastErr = "no-url"
        for (_, url) in urls.enumerated() {
            let etag = cachedEtag
            let r = fetchWithBackoff(urlString: url, etag: etag, timeout: 8)
            if r.status == 304 {
                let (cok, cerr) = verifyCached(machine: machine, build: build)
                print("[remote] ETAG HIT url=\(url) etag=\(cachedEtag) cache_verify=\(cok ? 1 : 0) err=\(cerr)")
                fflush(stdout)
                if cok {
                    return (true, "etag-hit")
                }
                lastErr = "cache-invalid:\(cerr)"
                continue
            }
            if r.status != 200 {
                let detail = r.error.isEmpty ? "http-\(r.status)" : r.error
                print("[remote] fetch fail url=\(url) status=\(r.status) err=\(detail)")
                fflush(stdout)
                lastErr = detail
                continue
            }
            guard let body = r.data, !body.isEmpty else {
                print("[remote] fetch fail url=\(url) empty-body")
                fflush(stdout)
                lastErr = "empty-body"
                continue
            }
            let (ok, err) = verifySigned(body, machine: machine, build: build, apply: false)
            if !ok {
                print("[remote] REJECT url=\(url) bytes=\(body.count) reason=\(err)")
                fflush(stdout)
                lastErr = "reject:\(err)"
                continue
            }
            // Atomic cache write + ETag/source metadata.
            do {
                try FileManager.default.createDirectory(at: paths.profile.deletingLastPathComponent(),
                                                        withIntermediateDirectories: true)
                try body.write(to: paths.profile, options: .atomic)
                try (r.etag ?? "").write(to: paths.etag, atomically: true, encoding: .utf8)
                try url.write(to: paths.source, atomically: true, encoding: .utf8)
            } catch {
                print("[remote] cache write failed: \(error.localizedDescription)")
                fflush(stdout)
                lastErr = "cache-write-failed"
                continue
            }
            let (cok, cerr) = verifyCached(machine: machine, build: build)
            print("[remote] ACCEPT url=\(url) bytes=\(body.count) etag=\((r.etag ?? "").isEmpty ? "none" : "present") cache_verify=\(cok ? 1 : 0) err=\(cerr) apply=next-restart")
            fflush(stdout)
            if cok {
                return (true, "accepted")
            }
            lastErr = "cache-verify-failed:\(cerr)"
        }
        print("[remote] FALLBACK offline/bundled/cache reason=\(lastErr)")
        fflush(stdout)
        return (false, "fallback:\(lastErr)")
    }

    func startAsync() {
        DispatchQueue.global(qos: .utility).async {
            _ = self.runUpdate(mode: "normal")
        }
    }

    private func clearCacheIfRequested() {
        guard CommandLine.arguments.contains("-profileclear") else { return }
        let (machine, build, _) = currentIdentity()
        let paths = cachePaths(machine: machine, build: build)
        let fm = FileManager.default
        try? fm.removeItem(at: paths.profile)
        try? fm.removeItem(at: paths.etag)
        try? fm.removeItem(at: paths.source)
        print("[remote] cache cleared machine=\(machine) build=\(build)")
        fflush(stdout)
    }

    func runProbe(offline: Bool, bad: Bool, raw: Bool = false) -> Bool {
        clearCacheIfRequested()
        let mode = offline ? "offline" : (bad ? "bad" : (raw ? "raw" : "normal"))
        let r = runUpdate(mode: mode)
        print("[profilenet] mode=\(mode) result=\(r.ok ? 1 : 0) status=\(r.status)")
        fflush(stdout)
        return r.ok
    }

    // MARK: - Local signature/validation selftest

    private func loadFixture(_ name: String) -> Data? {
        let bundle = Bundle.main
        if let p = bundle.path(forResource: name, ofType: "json") {
            return try? Data(contentsOf: URL(fileURLWithPath: p))
        }
        if let p = bundle.path(forResource: name, ofType: "json", inDirectory: "remote_profiles") {
            return try? Data(contentsOf: URL(fileURLWithPath: p))
        }
        return nil
    }

    func runSelfTest() -> Bool {
        let machine = String(cString: lara_profile_current_machine())
        let build = String(cString: lara_profile_current_build())
        var pass = true
        func report(_ name: String, _ ok: Bool, _ detail: String = "") {
            print("[profiletest] \(name)=\(ok ? 1 : 0) \(detail)")
            fflush(stdout)
            if !ok { pass = false }
        }
        guard let valid = loadFixture("iphone17,5-24a435.signed") else {
            report("fixture_loaded", false, "missing iphone17,5-24a435.signed.json")
            return false
        }
        report("fixture_loaded", true, "bytes=\(valid.count)")
        let (vok, verr) = verifySigned(valid, machine: "iPhone17,5", build: "24A435")
        report("valid_accept", vok, "err=\(verr)")

        // 1) tampered signature
        if var obj = (try? JSONSerialization.jsonObject(with: valid)) as? [String: Any],
           var sig = obj["signature_ed25519"] as? String {
            if let first = sig.first {
                sig.removeFirst()
                sig.append(first == "0" ? "1" : "0")
            }
            obj["signature_ed25519"] = sig
            if let bad = try? JSONSerialization.data(withJSONObject: obj) {
                let (ok, err) = verifySigned(bad, machine: "iPhone17,5", build: "24A435")
                report("tampered_signature_reject", !ok, "err=\(err)")
            } else { report("tampered_signature_reject", false, "encode-failed") }
        } else { report("tampered_signature_reject", false, "parse-failed") }

        // 2) envelope machine mismatch
        if var obj = (try? JSONSerialization.jsonObject(with: valid)) as? [String: Any] {
            obj["machine"] = "iPhone99,1"
            if let bad = try? JSONSerialization.data(withJSONObject: obj) {
                let (ok, err) = verifySigned(bad, machine: "iPhone17,5", build: "24A435")
                report("tampered_machine_reject", !ok, "err=\(err)")
            } else { report("tampered_machine_reject", false, "encode-failed") }
        }

        // 3) envelope build mismatch
        if var obj = (try? JSONSerialization.jsonObject(with: valid)) as? [String: Any] {
            obj["build"] = "24A437"
            if let bad = try? JSONSerialization.data(withJSONObject: obj) {
                let (ok, err) = verifySigned(bad, machine: "iPhone17,5", build: "24A435")
                report("tampered_build_reject", !ok, "err=\(err)")
            } else { report("tampered_build_reject", false, "encode-failed") }
        }

        // 4) valid signature over a different build payload, envelope claims 24A435
        if let other = loadFixture("iphone17,5-24a437.signed"),
           var obj = (try? JSONSerialization.jsonObject(with: other)) as? [String: Any] {
            obj["machine"] = "iPhone17,5"
            obj["build"] = "24A435"
            if let bad = try? JSONSerialization.data(withJSONObject: obj) {
                let (ok, err) = verifySigned(bad, machine: "iPhone17,5", build: "24A435")
                report("payload_build_mismatch_reject", !ok, "err=\(err)")
            } else { report("payload_build_mismatch_reject", false, "encode-failed") }
        }

        // 5) tampered profile payload (sha256/signature must reject)
        if var obj = (try? JSONSerialization.jsonObject(with: valid)) as? [String: Any],
           var prof = obj["profile"] as? [String: Any],
           var lo = prof["lara_offsets"] as? [String: Any] {
            if let v = lo["off_proc_p_pid"] as? NSNumber {
                lo["off_proc_p_pid"] = NSNumber(value: v.uint64Value + 1)
                prof["lara_offsets"] = lo
                obj["profile"] = prof
                if let bad = try? JSONSerialization.data(withJSONObject: obj) {
                    let (ok, err) = verifySigned(bad, machine: "iPhone17,5", build: "24A435")
                    report("tampered_payload_reject", !ok, "err=\(err)")
                } else { report("tampered_payload_reject", false, "encode-failed") }
            } else { report("tampered_payload_reject", false, "payload-shape") }
        }

        // 5b) envelope kernel_uuid mismatch must reject (signature still valid)
        if var obj = (try? JSONSerialization.jsonObject(with: valid)) as? [String: Any] {
            obj["kernel_uuid"] = "00000000-0000-0000-0000-000000000000"
            if let bad = try? JSONSerialization.data(withJSONObject: obj) {
                let (ok, err) = verifySigned(bad, machine: "iPhone17,5", build: "24A435")
                report("kernel_uuid_mismatch_reject", !ok, "err=\(err)")
            } else { report("kernel_uuid_mismatch_reject", false, "encode-failed") }
        }

        // 6) unknown build fail-closed still holds
        let supFake = "iPhone17,5".withCString { m in "FAKE999".withCString { b in lara_profile_supported(m, b) } }
        report("unknown_build_fail_closed", !supFake)

        let (cok, cerr) = verifyCached(machine: machine, build: build)
        print("[profiletest] cached_verify=\(cok ? 1 : 0) err=\(cerr)")
        fflush(stdout)
        print("[profiletest] result=\(pass ? 0 : 1)")
        fflush(stdout)
        return pass
    }
}
