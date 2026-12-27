//
//  CyanideStatusSupport.swift
//  lara — shared C-ABI bindings and helpers for the ported tweak views.
//

import Foundation
import SwiftUI
import UIKit

// MARK: - C bindings (implemented in lara/classes/cyanide_status)

@_silgen_name("cy_set_var_rw")
func cy_set_var_rw(_ ready: Int32)

@_silgen_name("cy_statbar_apply")
func cy_statbar_apply(_ proc: UnsafeMutableRawPointer?, _ celsius: Bool, _ showNet: Bool, _ showCPU: Bool, _ showLabels: Bool, _ networkOnly: Bool) -> Bool
@_silgen_name("cy_statbar_stop")
func cy_statbar_stop(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_statbar_forget")
func cy_statbar_forget()

@_silgen_name("cy_nsbar_apply")
func cy_nsbar_apply(_ proc: UnsafeMutableRawPointer?, _ position: Int32) -> Bool
@_silgen_name("cy_nsbar_stop")
func cy_nsbar_stop(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_nsbar_forget")
func cy_nsbar_forget()

@_silgen_name("cy_nicebarlite_apply")
func cy_nicebarlite_apply(_ proc: UnsafeMutableRawPointer?, _ json: UnsafePointer<CChar>?) -> Bool
@_silgen_name("cy_nicebarlite_stop")
func cy_nicebarlite_stop(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_nicebarlite_forget")
func cy_nicebarlite_forget()

@_silgen_name("cy_livewp_apply")
func cy_livewp_apply(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_livewp_stop")
func cy_livewp_stop(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_livewp_pause")
func cy_livewp_pause(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_livewp_resume")
func cy_livewp_resume(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_livewp_repair")
func cy_livewp_repair(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_livewp_swap")
func cy_livewp_swap(_ proc: UnsafeMutableRawPointer?, _ path: UnsafePointer<CChar>?) -> Bool
@_silgen_name("cy_livewp_forget")
func cy_livewp_forget()

@_silgen_name("cy_sbl_apply")
func cy_sbl_apply(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_sbl_stop")
func cy_sbl_stop(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_sbl_import_folder")
func cy_sbl_import_folder(_ path: UnsafePointer<CChar>?, _ name: UnsafePointer<CChar>?, _ errOut: UnsafeMutablePointer<CChar>?, _ errLen: Int) -> Bool
@_silgen_name("cy_sbl_import_archive")
func cy_sbl_import_archive(_ path: UnsafePointer<CChar>?, _ name: UnsafePointer<CChar>?, _ errOut: UnsafeMutablePointer<CChar>?, _ errLen: Int) -> Bool
@_silgen_name("cy_sbl_has_selected")
func cy_sbl_has_selected() -> Bool
@_silgen_name("cy_sbl_selected_name")
func cy_sbl_selected_name(_ out: UnsafeMutablePointer<CChar>?, _ outLen: Int)

@_silgen_name("cy_powercuff_apply")
func cy_powercuff_apply(_ level: UnsafePointer<CChar>?) -> Bool

@_silgen_name("cy_locationsim_apply")
func cy_locationsim_apply(_ lat: Double, _ lon: Double, _ alt: Double, _ hacc: Double, _ vacc: Double, _ host: UnsafePointer<CChar>?, _ launch: Bool, _ strict: Bool) -> Bool
@_silgen_name("cy_locationsim_stop")
func cy_locationsim_stop(_ host: UnsafePointer<CChar>?, _ launch: Bool, _ strict: Bool) -> Bool

@_silgen_name("cy_locationservices_enabled")
func cy_locationservices_enabled() -> Int32
@_silgen_name("cy_locationservices_wait")
func cy_locationservices_wait(_ enabled: Bool, _ timeoutMS: Int32) -> Bool
@_silgen_name("cy_locationservices_set")
func cy_locationservices_set(_ proc: UnsafeMutableRawPointer?, _ enabled: Bool, _ viaPrefs: Bool) -> Int32

@_silgen_name("cy_fastlockx_probe")
func cy_fastlockx_probe(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_fastlockx_run")
func cy_fastlockx_run(_ proc: UnsafeMutableRawPointer?, _ pulse: Bool, _ unlock: Bool, _ blockMusic: Bool, _ blockFlash: Bool, _ blockLPM: Bool, _ diag: Bool, _ interval: Double) -> Bool
@_silgen_name("cy_fastlockx_always_on")
func cy_fastlockx_always_on(_ proc: UnsafeMutableRawPointer?, _ enable: Bool, _ pulse: Bool, _ unlock: Bool, _ blockMusic: Bool, _ blockFlash: Bool, _ blockLPM: Bool, _ diag: Bool, _ interval: Double) -> Bool
@_silgen_name("cy_fastlockx_set_active")
func cy_fastlockx_set_active(_ proc: UnsafeMutableRawPointer?, _ active: Bool) -> Bool
@_silgen_name("cy_fastlockx_attempt_unlock")
func cy_fastlockx_attempt_unlock(_ proc: UnsafeMutableRawPointer?, _ diag: Bool) -> Bool
@_silgen_name("cy_fastlockx_disable_always_on")
func cy_fastlockx_disable_always_on(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_fastlockx_forget")
func cy_fastlockx_forget()

@_silgen_name("cy_stagestrip_apply")
func cy_stagestrip_apply(_ proc: UnsafeMutableRawPointer?, _ maxSlots: Int32) -> Bool
@_silgen_name("cy_stagestrip_start_loop")
func cy_stagestrip_start_loop()
@_silgen_name("cy_stagestrip_stop")
func cy_stagestrip_stop(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_stagestrip_running")
func cy_stagestrip_running() -> Bool
@_silgen_name("cy_stagestrip_forget")
func cy_stagestrip_forget()

@_silgen_name("cy_floatingdock_apply")
func cy_floatingdock_apply(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_floatingdock_stop")
func cy_floatingdock_stop(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_floatingdock_relayout")
func cy_floatingdock_relayout(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_floatingdock_has_state")
func cy_floatingdock_has_state() -> Bool
@_silgen_name("cy_floatingdock_forget")
func cy_floatingdock_forget()

@_silgen_name("cy_appswitchergrid_apply")
func cy_appswitchergrid_apply(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_appswitchergrid_stop")
func cy_appswitchergrid_stop(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_appswitchergrid_forget")
func cy_appswitchergrid_forget()

@_silgen_name("cy_lockedpreviews_apply")
func cy_lockedpreviews_apply(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_lockedpreviews_stop")
func cy_lockedpreviews_stop(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_lockedpreviews_relock_pending")
func cy_lockedpreviews_relock_pending() -> Bool
@_silgen_name("cy_lockedpreviews_forget")
func cy_lockedpreviews_forget()

@_silgen_name("cy_silentautomations_set")
func cy_silentautomations_set(_ proc: UnsafeMutableRawPointer?, _ hide: Bool) -> Int32
@_silgen_name("cy_silentautomations_status")
func cy_silentautomations_status(_ proc: UnsafeMutableRawPointer?) -> Int

@_silgen_name("cy_autoclose_apply")
func cy_autoclose_apply(_ proc: UnsafeMutableRawPointer?, _ bundleCSV: UnsafePointer<CChar>?) -> Bool
@_silgen_name("cy_autoclose_stop")
func cy_autoclose_stop(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_autoclose_forget")
func cy_autoclose_forget()

@_silgen_name("cy_carplaysiri_connected")
func cy_carplaysiri_connected() -> Bool
@_silgen_name("cy_carplaysiri_apply")
func cy_carplaysiri_apply() -> Int32

@_silgen_name("cy_gravitylite_apply")
func cy_gravitylite_apply(_ proc: UnsafeMutableRawPointer?, _ json: UnsafePointer<CChar>?) -> Bool
@_silgen_name("cy_gravitylite_stop")
func cy_gravitylite_stop(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_gravitylite_explosion")
func cy_gravitylite_explosion(_ proc: UnsafeMutableRawPointer?, _ force: Double) -> Bool
@_silgen_name("cy_gravitylite_forget")
func cy_gravitylite_forget()

@_silgen_name("cy_axonlite_apply")
func cy_axonlite_apply(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_axonlite_stop")
func cy_axonlite_stop(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_axonlite_stop_fast")
func cy_axonlite_stop_fast(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_axonlite_reset_selection")
func cy_axonlite_reset_selection(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_axonlite_cache_ready")
func cy_axonlite_cache_ready() -> Bool
@_silgen_name("cy_axonlite_forget")
func cy_axonlite_forget()

@_silgen_name("cy_killallapps_apply")
func cy_killallapps_apply(_ proc: UnsafeMutableRawPointer?, _ outKilled: UnsafeMutablePointer<Int32>?) -> Bool
@_silgen_name("cy_killallapps_forget")
func cy_killallapps_forget()

@_silgen_name("cy_appswitcher_remove")
func cy_appswitcher_remove(_ proc: UnsafeMutableRawPointer?, _ bundleID: UnsafePointer<CChar>?, _ delay: Double) -> Int32

@_silgen_name("cy_sbmat_items_json")
func cy_sbmat_items_json(_ out: UnsafeMutablePointer<CChar>?, _ outLen: Int)
@_silgen_name("cy_sbmat_apply")
func cy_sbmat_apply(_ proc: UnsafeMutableRawPointer?, _ json: UnsafePointer<CChar>?, _ whyOut: UnsafeMutablePointer<CChar>?, _ whyLen: Int) -> Bool

@_silgen_name("cy_sbcustomizer_apply")
func cy_sbcustomizer_apply(_ proc: UnsafeMutableRawPointer?, _ dockIcons: Int32, _ hsCols: Int32, _ hsRows: Int32, _ hideLabels: Bool, _ arrangePages: Bool, _ firstPageIcons: Int32, _ otherPageIcons: Int32, _ autoDockApp: Bool, _ dockAppBundleID: UnsafePointer<CChar>?) -> Bool
@_silgen_name("cy_sbcustomizer_hide_labels")
func cy_sbcustomizer_hide_labels(_ proc: UnsafeMutableRawPointer?) -> Int32
@_silgen_name("cy_sbcustomizer_swizzle_labels_hidden")
func cy_sbcustomizer_swizzle_labels_hidden(_ proc: UnsafeMutableRawPointer?) -> Int32
@_silgen_name("cy_sbcustomizer_restore_labels")
func cy_sbcustomizer_restore_labels(_ proc: UnsafeMutableRawPointer?) -> Int32
@_silgen_name("cy_sbcustomizer_labels_hook_active")
func cy_sbcustomizer_labels_hook_active() -> Int32
@_silgen_name("cy_sbcustomizer_forget_hook")
func cy_sbcustomizer_forget_hook()
@_silgen_name("cy_sbcustomizer_set_dock_labels")
func cy_sbcustomizer_set_dock_labels(_ proc: UnsafeMutableRawPointer?, _ show: Bool, _ mayForce: Bool) -> Int32
@_silgen_name("cy_sbcustomizer_swizzle_labels_shown")
func cy_sbcustomizer_swizzle_labels_shown(_ proc: UnsafeMutableRawPointer?) -> Int32

@_silgen_name("cy_tweaks_apply")
func cy_tweaks_apply(_ proc: UnsafeMutableRawPointer?, _ disableAppLibrary: Bool, _ disableIconFlyIn: Bool, _ zeroWakeAnimation: Bool, _ zeroBacklightFade: Bool, _ doubleTapToLock: Bool) -> Bool
@_silgen_name("cy_tweaks_hide_new_app_dots")
func cy_tweaks_hide_new_app_dots(_ proc: UnsafeMutableRawPointer?) -> Bool
@_silgen_name("cy_tweaks_undo_pending")
func cy_tweaks_undo_pending(_ tweak: Int32) -> Bool
@_silgen_name("cy_tweaks_undo")
func cy_tweaks_undo(_ proc: UnsafeMutableRawPointer?, _ tweak: Int32) -> Bool
@_silgen_name("cy_tweaks_read_lockscreen")
func cy_tweaks_read_lockscreen(_ proc: UnsafeMutableRawPointer?) -> Int64
@_silgen_name("cy_tweaks_extend_lockscreen")
func cy_tweaks_extend_lockscreen(_ proc: UnsafeMutableRawPointer?, _ seconds: Int64) -> Bool

@_silgen_name("cy_drag_apply")
func cy_drag_apply(_ proc: UnsafeMutableRawPointer?, _ coefficient: Double) -> Bool
@_silgen_name("cy_layout_prepare")
func cy_layout_prepare()
@_silgen_name("cy_layout_apply")
func cy_layout_apply(_ proc: UnsafeMutableRawPointer?, _ exL: Double, _ exR: Double, _ exT: Double, _ exB: Double, _ dockL: Double, _ dockR: Double, _ homeScale: Double, _ dockScale: Double) -> Bool
@_silgen_name("cy_layout_restore")
func cy_layout_restore(_ proc: UnsafeMutableRawPointer?) -> Bool

@_silgen_name("cy_fontpatch_adapt_file")
func cy_fontpatch_adapt_file(_ targetPath: UnsafePointer<CChar>?, _ sourcePath: UnsafePointer<CChar>?, _ outPath: UnsafeMutablePointer<CChar>?, _ outPathLen: Int, _ noteOut: UnsafeMutablePointer<CChar>?, _ noteLen: Int) -> Bool
@_silgen_name("cy_fontpatch_family")
func cy_fontpatch_family(_ path: UnsafePointer<CChar>?, _ out: UnsafeMutablePointer<CChar>?, _ outLen: Int)

@_silgen_name("cy_tendies_install")
func cy_tendies_install(_ path: UnsafePointer<CChar>?, _ msgOut: UnsafeMutablePointer<CChar>?, _ msgLen: Int) -> Int32
@_silgen_name("cy_tendies_remove_all")
func cy_tendies_remove_all(_ msgOut: UnsafeMutablePointer<CChar>?, _ msgLen: Int) -> Bool
@_silgen_name("cy_tendies_remove_path")
func cy_tendies_remove_path(_ path: UnsafePointer<CChar>?, _ msgOut: UnsafeMutablePointer<CChar>?, _ msgLen: Int) -> Bool

// MARK: - Helpers

func cyProcPtr(_ mgr: laramgr) -> UnsafeMutableRawPointer? {
    guard let proc = mgr.sbProc else { return nil }
    return Unmanaged.passUnretained(proc).toOpaque()
}

func cySyncVarRW(_ mgr: laramgr) {
    cy_set_var_rw((mgr.sbxready || mgr.vfsready) ? 1 : 0)
}

func cyCStringBuffer(_ capacity: Int = 512) -> [CChar] {
    [CChar](repeating: 0, count: capacity)
}

func cyString(from buffer: [CChar]) -> String {
    String(cString: buffer)
}

@ViewBuilder
func cyanideStatusFooter(_ text: String) -> some View {
    Text(L(text))
        .font(.footnote)
        .foregroundColor(.secondary)
}

struct CyanideStatusLogBox: View {
    @ObservedObject var logger = globallogger

    var body: some View {
        Section(header: HeaderLabel(text: "Log", icon: "terminal")) {
            Text(logger.logs.last ?? L("No logs yet"))
                .font(.system(size: 12, design: .monospaced))
                .lineLimit(6)
        }
    }
}

/// Common runner: performs blocking work off the main thread, logs the outcome.
func cyRunAction(_ mgr: laramgr, work: @escaping () -> String) {
    DispatchQueue.global(qos: .userInitiated).async {
        let message = work()
        DispatchQueue.main.async {
            mgr.logmsg(message)
        }
    }
}
