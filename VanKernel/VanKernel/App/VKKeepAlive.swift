//
//  VKKeepAlive.swift
//  Van-内核 v1.0.10 —— 后台保活（静音音频循环 + 中断抢回 + beginBackgroundTask + 日志）
//

import Foundation
import AVFoundation
import UIKit

final class VKKeepAlive {
    static let shared = VKKeepAlive()
    private var player: AVAudioPlayer?
    private var task: UIBackgroundTaskIdentifier = .invalid
    private var observersInstalled = false
    private(set) var logLines: [String] = []

    func note(_ s: String) {
        let line = "[ka] " + s
        if Thread.isMainThread { append(line) } else { DispatchQueue.main.async { self.append(line) } }
    }

    private func append(_ line: String) {
        logLines.append(line)
        if logLines.count > 60 { logLines.removeFirst(logLines.count - 60) }
        print(line)
    }

    var isPlaying: Bool { player?.isPlaying ?? false }

    private func installObservers() {
        if observersInstalled { return }
        observersInstalled = true
        let nc = NotificationCenter.default
        nc.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] n in
            guard let self else { return }
            let t = (n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt) ?? 0
            let began = AVAudioSession.InterruptionType.began.rawValue
            if t == began {
                self.note("中断 began → 立刻抢回播放")
                self.ensurePlaying()
            } else {
                let opt = (n.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt) ?? 0
                let resume = (opt & AVAudioSession.InterruptionOptions.shouldResume.rawValue) != 0
                self.note("中断 ended (shouldResume=\(resume ? 1 : 0)) → 重新播放")
                self.ensurePlaying()
            }
        }
        nc.addObserver(forName: AVAudioSession.mediaServicesWereResetNotification, object: nil, queue: .main) { [weak self] _ in
            guard let self else { return }
            self.note("mediaServicesWereReset → 重新 warmup")
            self.player = nil
            self.warmup()
        }
    }

    private func silentWAV(seconds: Double = 0.5, rate: Int = 8000) -> Data {
        let n = Int(Double(rate) * seconds)
        var d = Data()
        func le32(_ v: UInt32) { var x = v.littleEndian; withUnsafeBytes(of: &x) { d.append(contentsOf: $0) } }
        func le16(_ v: UInt16) { var x = v.littleEndian; withUnsafeBytes(of: &x) { d.append(contentsOf: $0) } }
        d.append(contentsOf: Array("RIFF".utf8)); le32(UInt32(36 + n)); d.append(contentsOf: Array("WAVE".utf8))
        d.append(contentsOf: Array("fmt ".utf8)); le32(16); le16(1); le16(1); le32(UInt32(rate)); le32(UInt32(rate)); le16(1); le16(16)
        d.append(contentsOf: Array("data".utf8)); le32(UInt32(n)); d.append(Data(count: n))
        return d
    }

    func warmup() {
        installObservers()
        do {
            let s = AVAudioSession.sharedInstance()
            try s.setCategory(.playback, options: [.mixWithOthers])
            try s.setActive(true)
        } catch { note("audio session: \(error.localizedDescription)") }
        if player == nil {
            do {
                let p = try AVAudioPlayer(data: silentWAV())
                p.numberOfLoops = -1
                p.volume = 0
                p.prepareToPlay()
                p.play()
                player = p
                note("静音音频循环 started playing=\(p.isPlaying ? 1 : 0)")
            } catch { note("player: \(error.localizedDescription)") }
        } else {
            ensurePlaying()
        }
    }

    func ensurePlaying() {
        do {
            try AVAudioSession.sharedInstance().setActive(true)
        } catch { }
        if let p = player {
            if !p.isPlaying { p.play() }
            note("ensurePlaying playing=\(p.isPlaying ? 1 : 0)")
        } else {
            warmup()
        }
    }

    func enterBackground() {
        warmup()
        if task == .invalid {
            task = UIApplication.shared.beginBackgroundTask(withName: "vankernel-keepalive") { [weak self] in
                self?.endTask()
            }
            note("beginBackgroundTask id=\(task.rawValue)")
        }
        note("进入后台 保活 playing=\(isPlaying ? 1 : 0)")
    }

    func endTask() {
        if task != .invalid {
            UIApplication.shared.endBackgroundTask(task)
            task = .invalid
            note("endBackgroundTask")
        }
    }

    func setActiveKernel(_ on: Bool) {
        UIApplication.shared.isIdleTimerDisabled = on
        note("isIdleTimerDisabled=\(on ? 1 : 0)")
    }
}
