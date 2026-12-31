//
//  VKOverlayFeed.swift  (v1.1)
//  把 VKGameReader 的框 → gQzOvRects（duo_milestone overlay 循环读）→ SpringBoard 窗口
//

import Foundation
import UIKit

final class VKOverlayFeed {
    static let shared = VKOverlayFeed()
    private var t: Timer?
    private var geomed = false

    func start(reader: VKGameReader) {
        stop()
        let b = UIScreen.main.bounds
        let sw = Double(max(b.width, b.height))
        let sh = Double(min(b.width, b.height))
        vk_ov_set_geom(sw, sh)
        geomed = true
        print("[ov] feed start sw=\(sw) sh=\(sh) readerScreen=\(reader.screenW)x\(reader.screenH)")
        t = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak reader] _ in
            guard let reader = reader else { return }
            let n = min(reader.boxes.count, 32)
            let k = sw / reader.screenW
            for i in 0..<n {
                let bb = reader.boxes[i]
                vk_ov_set_box(Int32(i), Float(bb.sx * k), Float(bb.sy * k), Float(bb.w * k), Float(bb.h * k))
            }
            vk_ov_set_count(Int32(n))
        }
    }

    func stop() {
        t?.invalidate(); t = nil
        vk_ov_set_count(0)
        if geomed { vk_ov_stop() }
    }
}
