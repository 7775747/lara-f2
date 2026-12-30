import AVKit
import AVFoundation
import UIKit
import CoreGraphics

/// 画中画小雷达：系统 PiP 浮窗（浮在游戏上，不怕划掉）
final class QZPipRadar: NSObject, AVPictureInPictureControllerDelegate,
                        AVPictureInPictureSampleBufferPlaybackDelegate {
    static let shared = QZPipRadar()

    private var pip: AVPictureInPictureController?
    private var layer: AVSampleBufferDisplayLayer?
    private var timer: Timer?
    private var host: UIView?
    var feeds: () -> [(x: CGFloat, y: CGFloat, e: Bool)] = { [] }

    func start(on view: UIView) -> String {
        if let p = pip, p.isPictureInPictureActive { return "小雷达已在跑" }
        let l = AVSampleBufferDisplayLayer()
        l.frame = CGRect(x: 0, y: 0, width: 200, height: 200)
        l.videoGravity = .resizeAspect
        var tb: CMTimebase?
        CMTimebaseCreateWithMasterClock(allocator: kCFAllocatorDefault,
                                        masterClock: CMClockGetHostTimeClock(),
                                        timebaseOut: &tb)
        if let tb = tb {
            l.controlTimebase = tb
            CMTimebaseSetTime(tb, time: CMTime(seconds: CACurrentMediaTime(), preferredTimescale: 600))
            CMTimebaseSetRate(tb, rate: 1.0)
        }
        view.layer.addSublayer(l)
        layer = l
        host = view
        NSLog("[pip] layer added view=%@ size=%@", "\(view.bounds.size)", "\(l.frame.size)")
        do {
            let s = AVAudioSession.sharedInstance()
            try s.setCategory(.playback, mode: .moviePlayback, options: [.mixWithOthers])
            try s.setActive(true)
        } catch {
            NSLog("[pip] audio session error: %@", error.localizedDescription)
            return "音频会话失败：\(error.localizedDescription)"
        }
        let source = AVPictureInPictureController.ContentSource(
            sampleBufferDisplayLayer: l, playbackDelegate: self)
        let c = AVPictureInPictureController(contentSource: source)
        c.delegate = self
        c.canStartPictureInPictureAutomaticallyFromInline = false
        pip = c
        c.addObserver(self, forKeyPath: "isPictureInPicturePossible", options: [.new], context: nil)
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.12, repeats: true) { [weak self] _ in
            self?.tick()
        }
        tick()
        NSLog("[pip] created possible=%d active=%d", c.isPictureInPicturePossible ? 1 : 0, c.isPictureInPictureActive ? 1 : 0)
        if c.isPictureInPicturePossible { c.startPictureInPicture(); return "小雷达已起（画中画）" }
        return "小雷达已准备好（等系统放行）"
    }

    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
        guard keyPath == "isPictureInPicturePossible", let c = pip else { return }
        NSLog("[pip] possible changed -> %d active=%d", c.isPictureInPicturePossible ? 1 : 0, c.isPictureInPictureActive ? 1 : 0)
        if c.isPictureInPicturePossible && !c.isPictureInPictureActive {
            c.startPictureInPicture()
        }
    }

    func stop() {
        timer?.invalidate(); timer = nil
        pip?.stopPictureInPicture()
        layer?.removeFromSuperlayer(); layer = nil
        pip = nil
    }

    private func tick() {
        guard let l = layer else { return }
        var px: CVPixelBuffer?
        let attrs: [String: Any] = [kCVPixelBufferCGImageCompatibilityKey as String: true,
                                    kCVPixelBufferCGBitmapContextCompatibilityKey as String: true]
        CVPixelBufferCreate(kCFAllocatorDefault, 200, 200, kCVPixelFormatType_32BGRA,
                            attrs as CFDictionary, &px)
        guard let pb = px else { return }
        CVPixelBufferLockBaseAddress(pb, [])
        if let base = CVPixelBufferGetBaseAddress(pb) {
            let cs = CGColorSpaceCreateDeviceRGB()
            if let ctx = CGContext(data: base, width: 200, height: 200, bitsPerComponent: 8,
                                   bytesPerRow: CVPixelBufferGetBytesPerRow(pb), space: cs,
                                   bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue) {
                ctx.setFillColor(UIColor(white: 0.05, alpha: 0.85).cgColor)
                ctx.fill(CGRect(x: 0, y: 0, width: 200, height: 200))
                ctx.setFillColor(UIColor(white: 1, alpha: 0.35).cgColor)
                ctx.fillEllipse(in: CGRect(x: 96, y: 96, width: 8, height: 8))
                for f in feeds() {
                    let x = 100 + f.x * 90, y = 100 - f.y * 90
                    ctx.setFillColor((f.e ? UIColor.systemRed : UIColor.systemGreen).cgColor)
                    ctx.fillEllipse(in: CGRect(x: x - 3, y: y - 3, width: 6, height: 6))
                }
                ctx.setStrokeColor(UIColor(white: 1, alpha: 0.15).cgColor)
                ctx.strokeEllipse(in: CGRect(x: 10, y: 10, width: 180, height: 180))
            }
        }
        CVPixelBufferUnlockBaseAddress(pb, [])
        var info = CMSampleTimingInfo()
        info.presentationTimeStamp = CMTime(seconds: CACurrentMediaTime(), preferredTimescale: 600)
        info.duration = CMTime(value: 1, timescale: 12)
        var fmt: CMVideoFormatDescription?
        CMVideoFormatDescriptionCreateForImageBuffer(allocator: kCFAllocatorDefault, imageBuffer: pb, formatDescriptionOut: &fmt)
        if let fmt = fmt, let sb = try? CMSampleBuffer(imageBuffer: pb, formatDescription: fmt, sampleTiming: info) {
            l.enqueue(sb)
        }
    }

    // MARK: PiP delegates
    func pictureInPictureControllerDidStopPictureInPicture(_ c: AVPictureInPictureController) { NSLog("[pip] did stop") }
    func pictureInPictureController(_ c: AVPictureInPictureController, failedToStartPictureInPictureWithError error: Error) { NSLog("[pip] failed to start: %@", error.localizedDescription) }
    func pictureInPictureControllerDidStartPictureInPicture(_ c: AVPictureInPictureController) { NSLog("[pip] did start") }
    func pictureInPictureController(_ c: AVPictureInPictureController,
        restoreUserInterfaceForPictureInPictureStopWithCompletionHandler h: @escaping (Bool) -> Void) { h(false) }
    func pictureInPictureController(_ c: AVPictureInPictureController, setPlaying playing: Bool) {}
    func pictureInPictureControllerTimeRangeForPlayback(_ c: AVPictureInPictureController) -> CMTimeRange {
        CMTimeRange(start: CMTime(seconds: 0, preferredTimescale: 600), duration: .positiveInfinity)
    }
    func pictureInPictureControllerIsPlaybackPaused(_ c: AVPictureInPictureController) -> Bool { false }
    func pictureInPictureController(_ c: AVPictureInPictureController, didTransitionToRenderSize newRenderSize: CMVideoDimensions) {}
    func pictureInPictureController(_ c: AVPictureInPictureController, skipByInterval skipInterval: CMTime, completion completionHandler: @escaping () -> Void) { completionHandler() }
}
