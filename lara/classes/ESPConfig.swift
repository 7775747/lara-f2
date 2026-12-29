//
//  ESPConfig.swift
//  轻舟视界 · 绘制 / 自瞄 配置存储（写入 UserDefaults，重启保持）
//

import Foundation
import Combine

final class ESPConfig: ObservableObject {
    static let shared = ESPConfig()

    private let d = UserDefaults.standard

    // 绘制
    @Published var enabled: Bool     { didSet { d.set(enabled, forKey: "qz.draw.enabled") } }
    @Published var box: Bool         { didSet { d.set(box, forKey: "qz.draw.box") } }
    @Published var filled: Bool      { didSet { d.set(filled, forKey: "qz.draw.filled") } }
    @Published var skeleton: Bool    { didSet { d.set(skeleton, forKey: "qz.draw.skeleton") } }
    @Published var health: Bool      { didSet { d.set(health, forKey: "qz.draw.health") } }
    @Published var distance: Bool    { didSet { d.set(distance, forKey: "qz.draw.distance") } }
    @Published var name: Bool        { didSet { d.set(name, forKey: "qz.draw.name") } }
    @Published var team: Bool        { didSet { d.set(team, forKey: "qz.draw.team") } }
    @Published var line: Bool        { didSet { d.set(line, forKey: "qz.draw.line") } }
    @Published var knocked: Bool     { didSet { d.set(knocked, forKey: "qz.draw.knocked") } }
    @Published var vehicle: Bool     { didSet { d.set(vehicle, forKey: "qz.draw.vehicle") } }
    @Published var loot: Bool        { didSet { d.set(loot, forKey: "qz.draw.loot") } }
    @Published var maxDist: Double   { didSet { d.set(maxDist, forKey: "qz.draw.maxDist") } }
    @Published var lineWidth: Double { didSet { d.set(lineWidth, forKey: "qz.draw.lineWidth") } }
    @Published var opacity: Double   { didSet { d.set(opacity, forKey: "qz.draw.opacity") } }
    @Published var theme: Int        { didSet { d.set(theme, forKey: "qz.draw.theme") } }

    // 自瞄
    @Published var aimEnabled: Bool  { didSet { d.set(aimEnabled, forKey: "qz.aim.enabled") } }
    @Published var aimTouch: Bool    { didSet { d.set(aimTouch, forKey: "qz.aim.touch") } }
    @Published var aimFire: Bool     { didSet { d.set(aimFire, forKey: "qz.aim.fire") } }
    @Published var aimRecoil: Bool   { didSet { d.set(aimRecoil, forKey: "qz.aim.recoil") } }
    @Published var aimSkipBot: Bool  { didSet { d.set(aimSkipBot, forKey: "qz.aim.skipBot") } }
    @Published var aimBone: Int      { didSet { d.set(aimBone, forKey: "qz.aim.bone") } }
    @Published var aimRange: Double  { didSet { d.set(aimRange, forKey: "qz.aim.range") } }
    @Published var aimSpeed: Double  { didSet { d.set(aimSpeed, forKey: "qz.aim.speed") } }

    private init() {
        let dd = UserDefaults.standard
        func b(_ key: String, _ fallback: Bool) -> Bool {
            return dd.object(forKey: key) == nil ? fallback : dd.bool(forKey: key)
        }
        func n(_ key: String, _ fallback: Double) -> Double {
            return dd.object(forKey: key) == nil ? fallback : dd.double(forKey: key)
        }
        func i(_ key: String, _ fallback: Int) -> Int {
            return dd.object(forKey: key) == nil ? fallback : dd.integer(forKey: key)
        }

        enabled = b("qz.draw.enabled", false)
        box = b("qz.draw.box", true)
        filled = b("qz.draw.filled", false)
        skeleton = b("qz.draw.skeleton", true)
        health = b("qz.draw.health", true)
        distance = b("qz.draw.distance", true)
        name = b("qz.draw.name", true)
        team = b("qz.draw.team", false)
        line = b("qz.draw.line", true)
        knocked = b("qz.draw.knocked", true)
        vehicle = b("qz.draw.vehicle", false)
        loot = b("qz.draw.loot", false)
        maxDist = n("qz.draw.maxDist", 200)
        lineWidth = n("qz.draw.lineWidth", 1.5)
        opacity = n("qz.draw.opacity", 0.9)
        theme = i("qz.draw.theme", 0)

        aimEnabled = b("qz.aim.enabled", false)
        aimTouch = b("qz.aim.touch", false)
        aimFire = b("qz.aim.fire", false)
        aimRecoil = b("qz.aim.recoil", false)
        aimSkipBot = b("qz.aim.skipBot", true)
        aimBone = i("qz.aim.bone", 0)
        aimRange = n("qz.aim.range", 120)
        aimSpeed = n("qz.aim.speed", 8)
    }
}
