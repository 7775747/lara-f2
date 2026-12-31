//
//  VKKeepAlive.swift
//  Van-内核 v1.0.9 —— 后台保活（静音音频循环 + beginBackgroundTask）
//

import Foundation
import AVFoundation
import UIKit

final class VKKeepAlive {
    static let shared = VKKeepAlive()
    private var player: AVAudioPlayer?
    private var task: UIBackgroundTaskIdentifier = .invalid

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
        do {
            let s = AVAudioSession.sharedInstance()
            try s.setCategory(.playback, options: [.mixWithOthers])
            try s.setActive(true)
        } catch { print("[ka] audio session: \(error)") }
        if player == nil {
            do {
                let p = try AVAudioPlayer(data: silentWAV())
                p.numberOfLoops = -1
                p.volume = 0
                p.prepareToPlay()
                p.play()
                player = p
                print("[ka] silent audio loop started")
            } catch { print("[ka] player: \(error)") }
        } else { player?.play() }
    }

    func enterBackground() {
        warmup()
        if task == .invalid {
            task = UIApplication.shared.beginBackgroundTask(withName: "vankernel-keepalive") { [weak self] in
                self?.endTask()
            }
            print("[ka] beginBackgroundTask id=\(task.rawValue)")
        }
    }

    func endTask() {
        if task != .invalid {
            UIApplication.shared.endBackgroundTask(task)
            task = .invalid
        }
    }
}
