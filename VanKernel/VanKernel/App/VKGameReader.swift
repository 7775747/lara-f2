//
//  VKGameReader.swift
//  Van-内核 v1.0.10 —— 第 2 步「读取」+ App 内预览（不碰 SpringBoard）
//
//  allproc → ShadowTrackerExtra → proc/task/vm_map → kread
//  GEngine/GWorld → World → PersistentLevel → Actors → (坐标/血量/队伍/名字)
//  PlayerController → CameraManager → POV → ViewMatrix → W2S
//  对局判定：MatchState=="InProgress"(GNames 解 FName) × AlivePlayerNum>0 × 本地 Pawn
//  自检+自愈：每 30 帧重走世界链，换局/回大厅自动重找；失败原因 [rd] 日志
//

import Foundation
import Combine

struct VKBox: Identifiable {
    let id: String
    var sx: Double
    var sy: Double
    var w: Double
    var h: Double
    var dist: Double
    var hp: Double
    var team: Int
    var name: String
    var enemy: Bool
}

final class VKGameReader: ObservableObject {
    @Published var state: Int = 0            // 0 未读/大厅 1 大厅 2 对局
    @Published var boxes: [VKBox] = []
    @Published var fps: Double = 0
    @Published var line: String = "读取未启动"
    @Published var log: [String] = []
    @Published var running = false
    @Published var aliveNum: Int = 0

    // 预览画布（模拟屏幕）尺寸
    let screenW: Double = 960
    let screenH: Double = 540

    private var timer: Timer?
    private var frameNo = 0
    private var fpsFrames = 0
    private var fpsT = Date()
    private var needWorld = true
    private var lastHeal = -999
    private var world: UInt64 = 0
    private var level: UInt64 = 0
    private var gameState: UInt64 = 0
    private var pc: UInt64 = 0
    private var camLoc = SIMD3<Double>(0, 0, 0)
    private var camPitch: Double = 0
    private var camYaw: Double = 0
    private var camRoll: Double = 0
    private var camFov: Double = 90
    private var localPawn: UInt64 = 0
    private var localTeam: Int = -1
    private var baseAddr: UInt64 = 0
    private var gnames: UInt64 = 0
    private var nameCache: [UInt64: String] = [:]
    private var resolveCalls = 0
    private var healCalls = 0
    private var discovered = false
    private var camMgr: UInt64 = 0
    private var gamePid: Int = -1
    var statLine: String {
        return String(format: "resolveCalls=%d healCalls=%d world=0x%llx level=0x%llx gs=0x%llx pawn=0x%llx",
                      resolveCalls, healCalls, world, level, gameState, localPawn)
    }

    // 旧版 ShadowTrackerExtra 偏移（默认值；读不出时靠 [rd] 日志定位）
    struct Off {
        var gnames: UInt64 = 0x12886D28
        var gw: UInt64 = 0x11CEA348
        var worldLevel: UInt64 = 0xB8
        var worldGameState: UInt64 = 0x428
        var worldGameInstance: UInt64 = 0x1A0
        var giLocalPlayers: UInt64 = 0x38
        var pcPawn: UInt64 = 0x5D8
        var pcPawn2: UInt64 = 0x5E8
        var pcCamMgr: UInt64 = 0x4B0
        var levelActors: UInt64 = 0xA0
        var levelCount: UInt64 = 0xA8
        var actorFName: UInt64 = 0x18
        var actorPos: UInt64 = 0x180
        var actorHP: UInt64 = 0x1060
        var actorHPMax: UInt64 = 0x1068
        var actorTeam: UInt64 = 0xB78
        var actorState: UInt64 = 0x10E0
        var gsMatchState: UInt64 = 0x4A8
        var gsAliveNum: UInt64 = 0x5C8
        var camLoc: UInt64 = 0x650
        var camRot: UInt64 = 0x668
        var camFov: UInt64 = 0x680
    }
    var off = Off()

    // MARK: - 生命周期

    func start() {
        if running { return }
        running = true
        needWorld = true
        frameNo = 0
        lastHeal = -999
        rlog("读取启动（模拟屏 %.0fx%.0f）", screenW, screenH)
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        running = false
        boxes = []
        state = 0
        line = "读取已停止"
    }

    // MARK: - 日志

    private func rlog(_ s: String, _ args: CVarArg...) {
        let m = String(format: s, arguments: args)
        DispatchQueue.main.async {
            self.log.append("[rd] " + m)
            if self.log.count > 60 { self.log.removeFirst(self.log.count - 60) }
        }
    }

    // MARK: - 读内存

    private func r64(_ a: UInt64) -> UInt64 { vk_game_read64(a) }
    private func r32(_ a: UInt64) -> UInt32 { var v: UInt32 = 0; vk_game_read(a, &v, 4); return v }
    private func rf(_ a: UInt64) -> Double { var v: Float = 0; vk_game_read(a, &v, 4); return Double(v) }
    private func ri(_ a: UInt64) -> Int32 { var v: Int32 = 0; vk_game_read(a, &v, 4); return v }
    private func rstr(_ a: UInt64, _ n: Int) -> String {
        guard n > 0, n <= 64 else { return "" }
        var b = [CChar](repeating: 0, count: 65)
        let len = min(n, 64)
        vk_game_read(a, &b, len)
        b[len] = 0
        return String(cString: b)
    }

    // GNames → FName 字符串
    private func name(at idx: UInt32) -> String {
        guard idx > 0, gnames != 0 else { return "" }
        // FName: index → chunk/offset（UE4 分块，块大小 0x4000，表项 8 字节）
        let chunk = UInt64(idx / 0x4000)
        let inChunk = UInt64(idx % 0x4000)
        let tbl = r64(gnames + chunk * 8)
        guard tbl != 0 else { return "" }
        let entry = r64(tbl + inChunk * 8)
        guard entry != 0 else { return "" }
        let str = rstr(entry + 0x10, 32)
        return str
    }

    private func fname(_ obj: UInt64, _ off: UInt64) -> String {
        let n = r32(obj + off)
        return name(at: n)
    }

    // MARK: - 世界解析（GEngine/GWorld → World → PersistentLevel）

    // MARK: - 类名扫描找偏移（不信写死值）

    private func objName(_ obj: UInt64) -> String {
        if !isPtr(obj) { return "" }
        return fname(obj, off.actorFName)
    }

    /// 在 base[0..range) 里找 ptr → 对象名含 needle 的 qword；返回 (偏移, 对象)
    private func scanForClass(_ base: UInt64, _ range: Int, _ needle: String) -> (UInt64, UInt64, String)? {
        let low = needle.lowercased()
        var i = 0
        while i + 8 <= range {
            let v = r64(base + UInt64(i))
            if isPtr(v) {
                let n = objName(v)
                if !n.isEmpty && n.lowercased().contains(low) {
                    return (UInt64(i), v, n)
                }
            }
            i += 8
        }
        return nil
    }

    /// 用类名把 world 上的 GameState / GameInstance / PlayerController / CameraManager 找出来并写回偏移
    private func discoverWorldFields() {
        var hits: [String] = []
        // GameState
        if let (o, v, n) = scanForClass(world, 0x800, "gamestate") {
            if o != off.worldGameState {
                rlog("类名扫描：GameState @ world+0x%llx（原 0x%llx）→ 0x%llx (%@)", o, off.worldGameState, v, n)
                off.worldGameState = o
            }
            gameState = v; hits.append("GS")
        }
        // GameInstance
        var gi = r64(world + off.worldGameInstance)
        if let (o, v, n) = scanForClass(world, 0x800, "gameinstance") {
            if o != off.worldGameInstance {
                rlog("类名扫描：GameInstance @ world+0x%llx（原 0x%llx）→ 0x%llx (%@)", o, off.worldGameInstance, v, n)
                off.worldGameInstance = o
            }
            gi = v; hits.append("GI")
        }
        // LocalPlayer -> PlayerController
        if isPtr(gi) {
            if let (_, lp, n) = scanForClass(gi, 0x200, "localplayer") {
                if let (_, p, pn) = scanForClass(lp, 0x200, "playercontroller") {
                    pc = p; hits.append("PC:" + pn)
                } else {
                    rlog("类名扫描：LocalPlayer 0x%llx (%@) 里没找到 PlayerController", lp, n)
                }
            }
        }
        if !isPtr(pc) {
            if let (_, p, n) = scanForClass(world, 0x800, "playercontroller") { pc = p; hits.append("PC(world)") }
        }
        // Pawn（PC 前 0x2000）
        if isPtr(pc) {
            var pw = r64(pc + off.pcPawn)
            if !isPtr(pw) { pw = r64(pc + off.pcPawn2) }
            if let (o, v, n) = scanForClass(pc, 0x2000, "pawn") {
                if o != off.pcPawn { rlog("类名扫描：Pawn @ pc+0x%llx → 0x%llx (%@)", o, v, n); off.pcPawn = o }
                pw = v
            }
            if !isPtr(pw) { if let (_, v, n) = scanForClass(pc, 0x2000, "character") { pw = v; hits.append("Pawn(ch):" + n) } }
            localPawn = pw
        }
        // CameraManager
        if isPtr(pc) {
            if let (o, v, n) = scanForClass(pc, 0x2000, "cameramanager") {
                if o != off.pcCamMgr { rlog("类名扫描：CameraManager @ pc+0x%llx → 0x%llx (%@)", o, v, n); off.pcCamMgr = o }
                camMgr = v
            }
            if !isPtr(camMgr) { camMgr = pc }
        }
        // 相机 POV（FOV 20..150 校验）
        if isPtr(camMgr) {
            let lx = rf(camMgr + off.camLoc), ly = rf(camMgr + off.camLoc + 4), lz = rf(camMgr + off.camLoc + 8)
            let p = rf(camMgr + off.camRot), y = rf(camMgr + off.camRot + 4), f = rf(camMgr + off.camFov)
            if lx.isFinite && ly.isFinite && lz.isFinite && f > 20 && f < 150 {
                camLoc = SIMD3(lx, ly, lz); camPitch = p; camYaw = y; camFov = f
                hits.append("CAM")
            } else {
                rlog("相机校验失败 cam=0x%llx loc=(%.1f,%.1f,%.1f) fov=%.1f", camMgr, lx, ly, lz, f)
            }
        }
        localTeam = -1
        if isPtr(localPawn) { localTeam = Int(ri(localPawn + off.actorTeam)) }
        discovered = true
        rlog("类名扫描结果：%@（gs=0x%llx gi=0x%llx pc=0x%llx pawn=0x%llx cam=0x%llx team=%d）",
             hits.joined(separator: ","), gameState, gi, pc, localPawn, camMgr, localTeam)
    }

    private func actorsSane(_ lv: UInt64) -> Bool {
        guard isPtr(lv) else { return false }
        let arr = r64(lv + off.levelActors)
        let meta = r64(lv + off.levelCount)
        let n = Int(UInt32(truncatingIfNeeded: meta))
        return isPtr(arr) && n > 0 && n <= 4096
    }

    // 世界链（老 lara qz_proc.c 已验证路径）：
    //   GWorld = base+0x11CEA348 → World
    //   PersistentLevel 候选：world+0x30（老代码）/ world+0xB8
    //   world+0xA8 → Level 数组（num≈3）→ 每 Level +0xA0 Actors / +0xA8 Count
    private func resolveWorld() -> Bool {
        resolveCalls += 1
        if baseAddr == 0 { baseAddr = vk_game_base() }
        rlog("resolveWorld #%d 进入 base=0x%llx level=0x%llx", resolveCalls, baseAddr, level)
        if baseAddr == 0 {
            rlog("游戏主程序 base 未找到（pid=%d pmap=0x%llx）", vk_game_proc_find(), vk_game_pmap())
            return false
        }
        if gnames == 0 { gnames = r64(baseAddr + off.gnames) }
        var gw: UInt64 = 0
        for attempt in 1...5 {
            gw = r64(baseAddr + off.gw)
            if isPtr(gw) { break }
            rlog("GWorld 读 0（%d/5 次），重试…", attempt)
            usleep(2000)
        }
        if !isPtr(gw) {
            rlog("GWorld 读不到 base=0x%llx gw=0x%llx", baseAddr, gw)
            return false
        }
        world = gw
        gameState = r64(world + off.worldGameState)
        var chosen: UInt64 = 0
        let c30 = r64(world + 0x30)
        let cB8 = r64(world + 0xB8)
        if actorsSane(c30) { chosen = c30 }
        else if actorsSane(cB8) { chosen = cB8 }
        var lvnum = 0
        if chosen == 0 {
            let larr = r64(world + 0xA8)
            let lmeta = r64(world + 0xB0)
            let n = Int(UInt32(truncatingIfNeeded: lmeta))
            if isPtr(larr) && n > 0 && n <= 64 {
                lvnum = n
                for i in 0..<n {
                    let lv = r64(larr + UInt64(i) * 8)
                    if actorsSane(lv) { chosen = lv; break }
                }
            }
        }
        if chosen == 0 {
            rlog("PersistentLevel 无效（W+0x30=0x%llx W+0xB8=0x%llx W+0xA8 数组 n=%d）", c30, cB8, lvnum)
            return false
        }
        if level != 0 && level != chosen {
            rlog("世界链变化 level 0x%llx → 0x%llx", level, chosen)
        }
        level = chosen

        // 类名扫描：GameState / GameInstance / PlayerController / Pawn / CameraManager / 相机 POV
        if !discovered { discoverWorldFields() }

        rlog("世界解析 world=0x%llx level=0x%llx(c30=0x%llx cB8=0x%llx) gs=0x%llx pc=0x%llx pawn=0x%llx fov=%.0f",
             world, level, c30, cB8, gameState, pc, localPawn, camFov)
        return true
    }

    private func isPtr(_ v: UInt64) -> Bool {
        return v > 0x100000000 && (v >> 40) == 0
    }

    // MARK: - 对局判定（三重）

    private func checkMatch() -> Bool {
        var passed = 0
        // 1) MatchState == "InProgress"（GameState 的 FName 用 GNames 解）
        var ms = ""
        if isPtr(gameState) {
            ms = fname(gameState, off.gsMatchState)
        }
        if ms == "InProgress" { passed += 1 }
        // 2) AlivePlayerNum > 0
        var alive: Int32 = 0
        if isPtr(gameState) { alive = ri(gameState + off.gsAliveNum) }
        aliveNum = Int(alive)
        if alive > 0 { passed += 1 }
        // 3) 本地 Pawn 已生成
        if isPtr(localPawn) { passed += 1 }
        matchStateOKNow = (ms == "InProgress")
        if passed < 3 {
            state = 1
            line = String(format: "大厅（MatchState=%@ alive=%d pawn=%d）", ms.isEmpty ? "?" : ms, alive, isPtr(localPawn) ? 1 : 0)
            return false
        }
        state = 2
        line = String(format: "对局中 · 存活 %d", alive)
        return true
    }
    private var matchStateOKNow = false

    // MARK: - W2S

    private func w2s(_ p: SIMD3<Double>) -> (Double, Double, Bool)? {
        // 老 qz_proc.c 的三维矩阵版（pitch/yaw/roll，ndc 判定 inView）
        let D2R = Double.pi / 180
        let aspect = screenW / max(screenH, 1)
        let sp = sin(camPitch * D2R), cp = cos(camPitch * D2R)
        let syw = sin(camYaw * D2R), cyw = cos(camYaw * D2R)
        let sr = sin(camRoll * D2R), cr = cos(camRoll * D2R)
        let m00 = cp * cyw, m01 = cp * syw, m02 = sp
        let m10 = sr * sp * cyw - cr * syw
        let m11 = sr * sp * syw + cr * cyw
        let m12 = -sr * cp
        let m20 = -(cr * sp * cyw + sr * syw)
        let m21 = cyw * sr - cr * sp * syw
        let m22 = cr * cp
        let tanH = tan(camFov * D2R * 0.5)
        let dx = p.x - camLoc.x, dy = p.y - camLoc.y, dz = p.z - camLoc.z
        let xf = dx * m00 + dy * m01 + dz * m02
        let yf = dx * m10 + dy * m11 + dz * m12
        let zf = dx * m20 + dy * m21 + dz * m22
        if xf <= 1.0 { return nil }
        let ndcx = (yf / xf) / tanH
        let ndcy = (zf / xf) / (tanH / aspect)
        let inView = (ndcx > -1 && ndcx < 1 && ndcy > -1 && ndcy < 1)
        let sx = (ndcx * 0.5 + 0.5) * screenW
        let sy = (0.5 - ndcy * 0.5) * screenH
        return (sx, sy, inView)
    }

    // MARK: - 一帧

    private func tick() {
        guard running else { return }
        frameNo += 1
        fpsFrames += 1
        let now = Date()
        if now.timeIntervalSince(fpsT) >= 1.0 {
            fps = Double(fpsFrames) / now.timeIntervalSince(fpsT)
            fpsFrames = 0
            fpsT = now
        }

        // 游戏开没开：每 0.5s 查 allproc（0 → 等待；pid 变 → 重置）
        if frameNo % 10 == 0 {
            let p = vk_game_proc_find()
            if p < 0 {
                gamePid = -1
                boxes = []
                state = 0
                line = "游戏未启动（等待中）"
                return
            }
            if Int(p) != gamePid {
                let old = gamePid
                gamePid = Int(p)
                rlog("游戏已启动 pid=%d（原 %d）", gamePid, old)
                vk_game_reset()
                _ = vk_game_proc_find()
                baseAddr = 0; gnames = 0; world = 0; level = 0; needWorld = true; discovered = false
                nameCache.removeAll(); camMgr = 0; pc = 0; localPawn = 0; gameState = 0; gameState = 0
            }
        }

        // 每 30 帧（~0.5s）自检/自愈：坏链就重走世界链（不杀 App、不重新注入）
        let heal = (frameNo - lastHeal >= 30)
        if needWorld || heal {
            lastHeal = frameNo
            healCalls += 1
            // heal：每次都重走世界链（大厅时的 level 会被缓存成旧对象，进对局后要重拿）
            let ok = resolveWorld()
            if !ok {
                needWorld = true
                boxes = []
                state = 0
                line = String(format: "读取：世界链失效（resolveCalls=%d healCalls=%d）重找中…", resolveCalls, healCalls)
                if resolveCalls == 0 {
                    rlog("自检：resolveWorld 没被调用（resolveCalls=0）")
                }
                return
            }
            needWorld = false
        }

        // Actors TArray
        let arr = r64(level + off.levelActors)
        let meta = r64(level + off.levelCount)
        let num = Int(UInt32(truncatingIfNeeded: meta))
        if !isPtr(arr) || num <= 0 || num > 4096 {
            rlog("Actors 数组无效 arr=0x%llx num=%d", arr, num)
            needWorld = true
            boxes = []
            return
        }

        var out: [VKBox] = []
        var checked = 0
        var charCount = 0
        var camFound = false
        let lim = min(num, 256)
        for i in 0..<lim {
            let a = r64(arr + UInt64(i) * 8)
            if !isPtr(a) { continue }
            var nm = nameCache[a] ?? ""
            if nm.isEmpty {
                nm = fname(a, off.actorFName)
                if !nm.isEmpty { nameCache[a] = nm }
            }
            if nm.isEmpty { continue }
            let ln = nm.lowercased()
            // 老 qz_proc 的按名字找：相机 / PlayerState / PlayerController / 人物
            if ln.contains("playercameramanager") { camMgr = a; camFound = true; continue }
            if ln.contains("playerstate") { continue }
            if ln.contains("playercontroller") { if pc == 0 { pc = a }; continue }
            let isChar = (ln.contains("stextra") && ln.contains("char")) || ln.contains("simplechar")
                || ln.contains("trainplayerpawn") || ln.contains("chara")
            if !isChar { continue }
            charCount += 1

            let px = rf(a + off.actorPos)
            let py = rf(a + off.actorPos + 4)
            let pz = rf(a + off.actorPos + 8)
            if !px.isFinite || !py.isFinite || !pz.isFinite { continue }
            if abs(px) > 1e6 || abs(py) > 1e6 || abs(pz) > 1e6 { continue }
            let pos = SIMD3<Double>(px, py, pz)
            let dist = sqrt((pos - camLoc).x * (pos - camLoc).x + (pos - camLoc).y * (pos - camLoc).y + (pos - camLoc).z * (pos - camLoc).z)
            guard let sp = w2s(pos) else { continue }
            if !sp.2 { continue }                              // 只按 inView 出框（老规矩）
            let hp = rf(a + off.actorHP)
            let team = Int(ri(a + off.actorTeam))
            let enemy = (localTeam < 0) || (team != localTeam)
            if localPawn != 0 && a == localPawn { continue }
            checked += 1
            let h = max(8, (screenH * 1.4) / max(dist, 1))
            let w = h * 0.45
            out.append(VKBox(id: "a\(a)", sx: sp.0 - w / 2, sy: sp.1 - h, w: w, h: h,
                             dist: dist, hp: hp, team: team, name: nm, enemy: enemy))
        }

        // 相机：以名单里找到的 PlayerCameraManager 为准（FOV 20–150 校验）
        if camFound {
            let lx = rf(camMgr + off.camLoc), ly = rf(camMgr + off.camLoc + 4), lz = rf(camMgr + off.camLoc + 8)
            let p = rf(camMgr + off.camRot), y = rf(camMgr + off.camRot + 4)
            let rl = rf(camMgr + off.camRot + 8)
            let f = rf(camMgr + off.camFov)
            if lx.isFinite && ly.isFinite && lz.isFinite && f > 20 && f < 150 {
                camLoc = SIMD3(lx, ly, lz); camPitch = p; camYaw = y; camRoll = rl; camFov = f
            } else {
                rlog("相机校验失败 cam=0x%llx loc=(%.1f,%.1f,%.1f) fov=%.1f", camMgr, lx, ly, lz, f)
            }
        }

        // 判定：名单里 char>0 且找到相机 = 对局；否则大厅（MatchState 仅作辅助）
        var msText = "?"
        if isPtr(gameState) {
            let ms = fname(gameState, off.gsMatchState)
            if !ms.isEmpty && ms != "None" { msText = ms }
        }
        if charCount == 0 {
            state = 1
            boxes = []
            line = String(format: "大厅（char=0 cam=%d gs=%@）", camFound ? 1 : 0, msText)
            needWorld = true        // 大厅 → 下一帧立刻重解析（进对局时 level 会换）
            return
        }
        if !camFound {
            state = 1
            boxes = []
            line = String(format: "有 char=%d 但没找到相机（gs=%@）", charCount, msText)
            needWorld = true
            return
        }
        state = 2
        line = String(format: "对局中 · char=%d 框=%d gs=%@", charCount, out.count, msText)
        boxes = out
        if out.isEmpty && checked == 0 {
            rlog("扫描到 0 个敌人（actors=%ld）", num)
        }
    }
}
