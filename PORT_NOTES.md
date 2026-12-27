# PORT_NOTES — Cyanide Status / Theming / System / Experimental → lara

Ported into branch `port/status` (worktree `lara_port_status`, based on lara main v1.0.27).
No device access was used. All privileged logic uses lara's existing primitives:
`laramgr` state (`dsready`, `vfsready`, `sbxready`, `rcready`), `RemoteCall`
(`mgr.sbProc`, `laramgr.rcdestroy/rcinit`, `RemoteCall(process:useMigFilterBypass:)`),
`vfs_*` / `sbx_*` / `mgr.lara_overwritefile` / `mgr.vfsread`, and lara's APFS helpers.
No Cyanide exploit, kernel read/write, RemoteCall replacement, offset tables, or
method code was copied. No hardcoded offsets, no SPTM/AMFI logic, no compatibility
gates. Shared files were not edited.

## Attribution / Credits (AGPL-3.0)

Ported feature/tweak logic and UI adaptations are from **Cyanide** by kolbicz
(https://github.com/kolbicz/Cyanide, GNU AGPL-3.0). A copy of the license is in
`lara/classes/cyanide_status/LICENSE_Cyanide_AGPL-3.0.txt`. Upstream identifiers
that carried a project-specific codename were neutralized to `cy_*` / `CY*` in the
ported files; the banned substring is absent from all added files, comments and
strings.

Additional upstream credits carried over from the ported tweaks:
- cyanide-ios by d1y (StatBar/NSBar/NiceBar Lite/SnowBoard Lite/LiveWP adaptations)
- rpetrich (Powercuff)
- hxhlb/cyanide by Banana (iPad/Floating Dock)
- leminlimez (Nugget) and rooootdev (mond) for the .tendies format/install approach
- rooootdev/lara (MobileGestalt editor, Passcode origins, Font Overwrite/patcher concept)
- seo (RemoteCall) and the lara RemoteCall bridge
- Julio Verne (Gravity)
- huamidev (GestaltX; Green Tea restriction flag idea)
- kolbicz (CoreLocation simulation prototype) and ezzuldinSt (LSpoof references)
- All lara contributors and the existing lara PasscodeView/FontPicker/OTAView/GestaltView work.

## Integration snippets (shared files deliberately NOT edited)

Add a hub link to `lara/views/tweaks/TweaksView.swift`:

```swift
Section(header: HeaderLabel(text: "Cyanide Status", icon: "ant.fill")) {
    NavigationLink("Status / Theming / System / Experimental",
                   destination: CyanideStatusHubView(mgr: mgr))
        .disabled(!mgr.dsready)
}
```

Or add granular links (disabled conditions match each feature's readiness):

```swift
// Status Bar
NavigationLink("StatBar", destination: StatBarView(mgr: mgr)).disabled(!mgr.rcready)
NavigationLink("NSBar", destination: NSBarView(mgr: mgr)).disabled(!mgr.rcready)
NavigationLink("NiceBar Lite", destination: NiceBarLiteView(mgr: mgr)).disabled(!mgr.rcready)

// Theming
NavigationLink("SnowBoard Lite", destination: SnowBoardLiteView(mgr: mgr)).disabled(!mgr.rcready)
NavigationLink("LiveWP", destination: LiveWPView(mgr: mgr)).disabled(!mgr.rcready)
NavigationLink("Passcode Style (Extras)", destination: PasscodeStyleView(mgr: mgr)).disabled(!mgr.sbxready)

// System
NavigationLink("Powercuff", destination: PowercuffView(mgr: mgr)).disabled(!mgr.dsready)
NavigationLink("Location Simulator", destination: LocationSimulatorView(mgr: mgr)).disabled(!mgr.dsready)
NavigationLink("Location Services", destination: LocationServicesView(mgr: mgr)).disabled(!mgr.dsready)
NavigationLink("Watch Pairing Override", destination: WatchPairingOverrideView(mgr: mgr)).disabled(!mgr.sbxready)
NavigationLink("Call Recording Sound", destination: CallRecordingSoundView(mgr: mgr)).disabled(!mgr.sbxready)
NavigationLink("OTA Updates (Extras)", destination: OTAExtrasView(mgr: mgr)).disabled(!mgr.sbxready && !mgr.vfsready)
NavigationLink("Supervision", destination: SupervisionView(mgr: mgr)).disabled(!mgr.sbxready)
NavigationLink("MobileGestalt Extras", destination: MobileGestaltExtrasView(mgr: mgr)).disabled(!mgr.sbxready)

// Experimental / Beta
NavigationLink("Dynamic Stage Lite", destination: DynamicStageLiteView(mgr: mgr)).disabled(!mgr.rcready)
NavigationLink("FastLockX Lite", destination: FastLockXLiteView(mgr: mgr)).disabled(!mgr.rcready)
NavigationLink("Stage Strip", destination: StageStripView(mgr: mgr)).disabled(!mgr.rcready)
NavigationLink("Font Patcher", destination: FontPatcherView(mgr: mgr)).disabled(!mgr.sbxready && !mgr.vfsready)
NavigationLink("Tendies Wallpapers", destination: TendiesView(mgr: mgr)).disabled(!mgr.sbxready)

// SpringBoard Extras
NavigationLink("Floating Dock", destination: FloatingDockView(mgr: mgr)).disabled(!mgr.rcready)
NavigationLink("App Switcher Grid", destination: AppSwitcherGridView(mgr: mgr)).disabled(!mgr.rcready)
NavigationLink("Locked App Previews", destination: LockedPreviewsView(mgr: mgr)).disabled(!mgr.rcready)
NavigationLink("Silent Automations", destination: SilentAutomationsView(mgr: mgr)).disabled(!mgr.rcready)
NavigationLink("Auto-Close Switcher", destination: SwitcherAutoCloseView(mgr: mgr)).disabled(!mgr.rcready)
NavigationLink("CarPlay without Siri", destination: CarPlaySiriView(mgr: mgr)).disabled(!mgr.dsready)
NavigationLink("Gravity Lite", destination: GravityLiteView(mgr: mgr)).disabled(!mgr.rcready)
NavigationLink("Axon Lite", destination: AxonLiteView(mgr: mgr)).disabled(!mgr.rcready)
NavigationLink("Kill All Apps", destination: KillAllAppsView(mgr: mgr)).disabled(!mgr.rcready)
NavigationLink("SpringBoard Materials", destination: SpringBoardMaterialsView(mgr: mgr)).disabled(!mgr.rcready)
NavigationLink("SpringBoard Customizer", destination: SpringBoardCustomizerView(mgr: mgr)).disabled(!mgr.rcready)
NavigationLink("SpringBoard Tweaks", destination: SpringBoardTweaksView(mgr: mgr)).disabled(!mgr.rcready)
NavigationLink("Layout Extras", destination: LayoutExtrasView(mgr: mgr)).disabled(!mgr.rcready)
NavigationLink("Animation Speed", destination: DragCoefficientView(mgr: mgr)).disabled(!mgr.rcready)
```

### Bridging imports

**None required.** `lara-Bridging-Header.h` was not edited. The ported Objective-C/C
files live under `lara/classes/cyanide_status/` and are compiled automatically by
the project's `PBXFileSystemSynchronizedRootGroup`. Swift views call C-ABI wrappers
in `CYStatusAPI.m` / `CYRemoteCompat.m` through `@_silgen_name` declarations in
`lara/views/tweaks/cyanide/status/CyanideStatusSupport.swift`. Existing bridged lara
functions (`ota_set_disabled`, `findcachedataoff`, `mgr.lara_overwritefile`, etc.)
are used directly.

Resources `Themes-iOS6.plist`, `StartDisclosureWithTone.m4a` and
`StopDisclosure.caf` were copied into `lara/classes/cyanide_status/` and are present
in the built `.app` bundle (verified after build).

### Localization keys

English fallback works without adding keys. To localize, add these keys to
`lara/en.lproj/Localizable.strings` (and zh-Hans/zh-Hant as desired):

```text
%@ failed. Check the log.
%@ failed: %@
%@ saved.
%@ succeeded.
%@: %d item(s).
%d digits
%d of %d update daemons blocked.
%lld s
Action failed. Check the log.
Actions
Activate Supervision
Adapting font…
Adapts a normal font to the system font's weight axes (and each Lock Screen clock face for the collection) before overwriting. The original is backed up in Documents/Fonts/Originals. Respring to apply.
All privileged actions use lara's existing RemoteCall, VFS and SBX primitives. Ported from Cyanide (AGPL-3.0); see PORT_NOTES.md for attribution and integration notes.
Allows Rotation
Already supervised by another organization; left unchanged.
Already supervised by lara.
Also target strict hosts
Altitude (m)
Angular Resistance
Animation Drag Coefficient
Applied %d file(s), failed %d.
Applied thermal level: %@.
Applied.
Applied. Reboot to see changes.
Applied. Respring if a surface did not refresh.
Applied. Respring if layout did not update.
Applied. Undo or respring to revert.
Applied: %@
Apply
Apply / Start Overlay
Apply Auto-Close List
Apply Axon Lite
Apply Coefficient
Apply Customizer
Apply failed or partially applied. Check the log.
Apply failed. Check the log.
Apply iPad Dock
Apply Layout Extras
Apply Lock Screen Duration
Apply MobileGestalt Extras
Apply Pairing Override
Apply Passcode Style
Apply Powercuff Level
Apply SpringBoard Tools
Apply SpringBoard Tweaks
Apply Theme in SpringBoard
Apply Wallpaper
Apply while the car is connected. Attaches to the CarPlay process and makes its Siri monitor answer YES for this connection.
Applying theme…
Applying…
Apps
Arrange Pages
Attaching to CarPlay…
Attaching to thermalmonitord…
Attempt Unlock
Attempt Unlock Now
Authorized (shown)
Auto-add App to Dock
Backed up files
Backs up the stock sounds in Documents/CallRecordingSoundBackups before replacing them. Respring or restart call services for the change to take effect.
Backups discarded. A future Apply will treat the current art as the original.
Battery
Battery Temp
Below 1.0 speeds up SpringBoard animations; above 1.0 slows them down.
Block on Flashlight
Block on Low Power Mode
Block on Music
Blur
Bottom Center
Bottom Left
Bottom Right
Bounce
Bundle IDs separated by spaces or commas
Cache
CarPlay isn't connected.
CarPlay process
CarPlay works without Siri until the car disconnects.
Celsius
Center
Check Connection
Clear All Keys
Clear failed.
Clear Override
Cleared %d override key(s).
Cleared selected digits.
Clearing override…
Close All Running Apps
Closed %d app(s).
Closing apps…
Coefficient
Color
Compatibility index missing or unreadable.
Content
Coordinates
Copies descriptor folders into PosterBoard's extension store with fresh wallpaper ids and restarts PosterBoard. At most 10 wallpapers per install.
Could not load MobileGestalt cache.
Could not read CloudConfigurationDetails.plist.
Could not read disabled.plist.
Could not read patched font.
Could not read the plist.
Could not serialize the property list.
CPU Usage
Current
Current floor
Current IP
Current Keypad
Custom Text
Date
Date / Time
Deactivate Supervision
Delete
Denied (hidden)
Diagnostic Logging
Disable Always-On Retry
Disable App Library
Disable Icon Fly-In
Disable OTA Updates
Disable Wallpaper Parallax
Disabled
Disabling OTA updates…
Discard Original Backups
Disclosure sounds
Display
Dock & Grid
Dock app bundle ID
Dock Extra Left
Dock Extra Right
Dock Icon Scale %
Dock icons: %d
Dock Spacing
Done.
Done. Reboot to apply.
Double-Tap to Lock
Dynamic Stage Lite installed.
Enable Always-On Retry
Enable Grid App Switcher
Enable OTA Updates + Cleanup
Enabling OTA updates…
Enter a positive number of seconds.
Explode
Explosion
Explosion Force
Export Backups to Documents
Exported to Documents/%@
Extra Bottom
Extra Left
Extra Right
Extra Top
Extras
Failed or unsupported.
Fast Cleanup
Fast Stop
File
First page icons: %d
Font adaptation failed.
Font is too large (%d > %d bytes).
Fonts
Forget Saved State
Forgot saved Dock state.
Forgot saved state.
Free Disk
Free RAM
Friction
Gravity failed. Check the log.
Gravity started.
Hide
Hide Automation Banners
Hide Home Icon Labels
Hide Labels
Hide Labels Now
Hide New App Dots
Home columns: %d
Home Grid Spacing
Home Icon Scale %
Home rows: %d
Horizontal Accuracy (m)
Host Process
Host process
Icon Scale
Import
Import .zip / .theme Archive
Import a .ttf, .otf or .ttc font.
Import Backup Folder
Import Font
Import Style Folder
Import Theme Folder
Import Video
Imported %d backup file(s).
Imported %d key(s).
In memory for the current SpringBoard session; a respring restores Apple's recipes.
In memory for the current SpringBoard session; a respring restores stock layout and labels.
In memory for the current SpringBoard session; a respring restores stock.
In memory for the current SpringBoard session; Stop or a respring restores normal icon layout.
In memory for the current SpringBoard session; Stop or a respring restores the stock Dock.
Include Dock
Incomplete or failed. Check the log.
Initial cache
Install .tendies Pack
Install Durable Hide Labels
Install Dynamic Stage Lite
Install failed. Check the log.
Install Show Labels Hook
Installed
Installed %d wallpaper(s).
Installed wallpapers
Installing…
Installs a floating picker and app windows in SpringBoard. A respring or Stop removes them. Keep the SpringBoard RemoteCall session open while this is running.
Internal Features
Invalid coordinates.
Invalid property list; write aborted.
iOS 6 Theme
iPadOS Interface (Risky)
Label Hooks
Labels
Latitude
Launch host if needed (Maps)
Layout
Lift Siri Lock-Out
Loaded.
Location Services
Location Services turned off.
Location Services turned on.
Lock Previews Again
Lock Screen Duration
Longitude
Lunar Date
Magnitude
Makes BulletinBoard treat Face ID-protected apps as unlocked for preview settings. Opening the app still requires Face ID.
Manual/test helper. It does not inject hooks; it asks SpringBoard to pulse Face ID retry and optionally unlock. Always-On schedules timers in SpringBoard until disabled or respring.
Mark Always-On Active
Mark Always-On Inactive
Max floating apps: %d
Max pairing: %d
Min pairing (chip ID): %d
Min pairing: %d
Min quick switch: %d
Minimum values must not exceed the maximum.
Mode
Modifies launchd's disabled.plist through lara's VFS primitive. Enabling also resets the OTA catalog preference and the MobileGestalt internal flags. Reboot to apply.
Network Only
Network Speed
No latestAssetURL in com.apple.nanoregistryd.plist.
No logs yet
No original backup for this target.
No original backups found.
No override plist found.
None
Not saved
Not supervised (stock).
Not supervised; nothing to change.
Nothing installed.
Notification grouping overlay rendered in SpringBoard. Stop or a respring restores stock notifications.
Off
Only changes the IsSupervised flag and OrganizationName in CloudConfigurationDetails.plist. A device supervised by a real organization is left alone. Reopen Settings to see the result.
Operation failed. Check the log.
Options
Organization
Original backup
Original Backups
Original cache restored.
Original font restored. Respring to apply.
Other page icons: %d
Overlay
Overlay stopped.
Overlay update failed. Check the log.
Overlay updated.
Pairing Limits
Pairing override written. Respring before pairing.
Patch & Apply Font
Path
Pause
Playback
Plist backup restored.
Plist missing; activation will create it.
Position
Powercuff failed. Check the log.
Preset
Presets
Probe SpringBoard
Pulse Face ID Retry
Read Current Value
Refresh Interval
Refresh Preview
Refresh State
Refreshed.
Relayout
Relayout Dock
Reload
Reload Items
Relock pending
RemoteCall on SpringBoard is not ready.
Remove All Installed Wallpapers
Remove China Restrictions (Experimental)
Remove Duration Override
Remove failed.
Remove Lock Screen Duration
Removed.
Repair
Repair Layers
Request sent; state did not change yet. Open Settings once and retry.
Request was not sent (target unavailable).
Requesting location simulation…
Requires Apple Maps installed and set up when using Maps as the host. Only apps that respect simulated locations will use this point.
Reset All to Visible
Reset Grouping Selection
Reset Selection
Reset to 1.0
Resistance
Restore
Restore failed.
Restore failed. Check the log.
Restore failed. Respring may be needed.
Restore Label Hooks
Restore Labels
Restore Original Cache
Restore Original Digits
Restore Original Font
Restore Original Sounds
Restore Plist Backup
Restore Real Location
Restore request sent.
Restore Stock Icons
Restore Stock Layout
Restore Stock Switcher
Restored %d file(s), failed %d.
Restored %d sound(s).
Restoring real location…
Restoring…
Resume
Retry Interval
Run Once
SBX is not ready.
SBX/VFS is not ready.
Seconds
Seed failed.
Seed Phone Compatibility Index
Seeded %@ = %d.
Seeding compatibility index…
Selected Theme
Send via Preferences fallback
Sending request…
Sent; not yet saved.
Serialization failed.
Shortcuts notification setting
Show
Show Dock Labels
Show Locked App Previews
Show Shortcuts Notifications
Silence Disclosure Sounds
Silenced %d of %d sound(s).
Silencing…
Simulate Location
Simulation failed. Check the log.
Simulation started.
Spacing deltas are added to SpringBoard's defaults. Scale 100% leaves icons unchanged. In memory until respring or Restore.
Stage Strip shares the floating-window engine with Dynamic Stage Lite. Upstream keeps the visible left-edge sidebar disabled while the scene-compositing primitive is proven; this build exposes the same install/stop controls.
Stage Strip started.
Start failed. Check the log.
Start Gravity
Start Stage Strip
Starting…
Status
Stock
Stock icons restored.
Stop
Stop / Restore Icons
Stop / Restore Stock Dock
Stop / Restore Wallpaper
Stop and Clean Up
Stop Auto-Close
Stop Axon Lite
Stop failed. Check the log.
Stop incomplete; respring to clear.
Stop Overlay
Stop Stage Strip
Stopped.
Stopping…
Strip slots: %d
Style Digits
Supervised by another organization; left alone.
Supervised by another organization; left unchanged.
Supervised by lara.
Supervision
Supervision activated.
Supervision deactivated.
Swizzle Hide Labels
Swizzle Show Labels
System
System Item
Tap Refresh to read OTA daemon state.
Target
TelephonyUI cache not found.
Theme
Theme applied.
Theme apply failed. Check the log.
Theme imported.
Themes
Thermal Level
Thermal State
These are pairing protocol generations, not Apple Watch model numbers. Respring or reboot after applying so the system reloads the values.
These keys modify the MobileGestalt cache. A reboot is required. Keep a backup; enabling the iPadOS interface is risky and unsupported with an alphanumeric passcode.
This iOS version has no known Siri check.
Time Format
Today Traffic
Top Left
Top Right
Turn Location Services Off
Turn Location Services On
Tweaks
Undo
Undo Journal
Update Once
Updating…
Uptime
Use watchOS Range 99/23/10/6
Uses SpringBoard's own application controller to ask each user app to exit, skipping lara, SpringBoard and system UI services. No static addresses are used.
Value
Vertical Accuracy (m)
Video
Video imported.
Visible
Wallpaper
Weather
Weather Text
When one of the listed apps quits, SpringBoard removes its App Switcher card. Lives in SpringBoard until a respring.
Working…
Write failed. Check the log.
Writes Shortcuts' notification authorization through SpringBoard's bulletin server. Automations still run; only the banner is hidden.
Writing cache…
Writing override…
Writing…
Zero Backlight Fade
Zero Wake Animation
```

## What was ported (file map)

### Status Bar
- **StatBar** — `lara/classes/cyanide_status/statbar.{h,m}`, `StatBarView.swift`.
  Battery temp (local IOKit / remote IOKit fallback), free RAM, CPU, network speed;
  live refresh while the view is open. Stop/Forget supported.
- **NSBar** — `nsbar.{h,m}`, `NSBarView.swift`. Network speed overlay with 5 positions.
- **NiceBar Lite** — `nicebarlite.{h,m}`, `nicebarlite_traffic_counter.{h,c}`,
  `NiceBarLiteView.swift`. 5 configurable slots (custom text, system items, date/time
  format, weather text), Celsius, JSON config passed to the ObjC engine.

### Theming
- **SnowBoard Lite** — `snowboardlite.{h,m}`, `themer.{h,m}`, `sb_walk.{h,m}`,
  `map_app.{h,m}`, `SBLArchiveExtractor.{h,m}`, `Themes-iOS6.plist`,
  `SnowBoardLiteView.swift`. Local folder and `.zip`/`.theme`/`.deb` archive import,
  manifest, previews, built-in iOS 6 theme, apply in SpringBoard, restore stock.
- **LiveWP** — `livewp.{h,m}`, `LiveWPView.swift`. Video import to
  `Documents/LiveWP`, apply/pause/resume/repair/stop/swap.
- **Passcode Style (extras)** — `PasscodeStyleView.swift`. Extends lara's existing
  PasscodeView (kept untouched): per-digit photo picker, style folder import, live
  keypad preview, verified apply with rollback, backup export/import, restore, and
  discard-originals. Uses lara SBX/VFS overwrite helpers.

### System
- **Powercuff** — `powercuff.{h,m}`, `PowercuffView.swift`. off/nominal/light/moderate/heavy.
- **Location Simulator** — `location_sim.{h,m}`, `LocationSimulatorView.swift`.
  Static point, presets, host process, launch host, strict hosts, restore.
- **Location Services** — `location_services.{h,m}`, `LocationServicesView.swift`.
  On/off with wait-for-state and Preferences fallback.
- **Watch Pairing Override** — `WatchPairingOverrideView.swift`. Reads/writes the
  four NanoRegistry pairing keys, preset 99/23/10/6, clear override, seed current
  phone into `NanoRegistryPairingCompatibilityIndex.plist` with backup.
- **Call Recording Sound** — `CallRecordingSoundView.swift` + bundled silent
  payloads. Back up originals, silence, restore, status.
- **OTA Updates (Extras)** — `OTAExtrasView.swift`. Reads launchd `disabled.plist`
  status, disables/enables via lara's `ota_set_disabled`, and on enable runs the
  missing cleanup (OTA catalog prefs `SUQueryCustomerBuilds` + MobileGestalt internal
  flags zeroed). Existing lara `OTAView` remains untouched.
- **Supervision** — `SupervisionView.swift`. Activate/deactivate with organization
  name `lara`, preserves originals, backs up the plist, refuses to overwrite another
  organization, restore backup.
- **MobileGestalt Extras** — `MobileGestaltExtrasView.swift`. Adds Cyanide's extras
  on top of lara's GestaltView (untouched): disable wallpaper parallax, Green Tea
  restriction removal, iPadOS interface, internal flags, dated backups and restore
  original cache.

### Experimental / Beta and SpringBoard extras
- **Dynamic Stage Lite** — `stagestrip.{h,m}` (upstream labels the picker/windows
  "Dynamic Stage Lite"), `DynamicStageLiteView.swift`. Install/start/stop, 1-4 slots.
- **Stage Strip** — `StageStripView.swift` (shared upstream stagestrip engine; exposes
  install/stop controls with 1-4 slots; upstream sidebar flag remains at its default).
- **FastLockX Lite** — `fastlockx_lite.{h,m}`, `FastLockXLiteView.swift`. Probe, run
  once, always-on enable/disable, active/inactive, manual unlock attempt.
- **Font Overwrite/Patcher enhancements** — `font_patcher.{h,m}`,
  `FontPatcherView.swift`. On-device adaptation to system weight axes (including
  `.ttc` collections for the Lock Screen clock), extra targets (System/Italic/Mono/
  Clock), size guard, original backup and restore. lara's `FontPicker` remains
  untouched.
- **Tendies Wallpapers** — `tendies.{h,m}`, `TendiesView.swift`. Install/remove
  `.tendies` packs, bookkeeping, PosterBoard restart via lara `proclist` + `kill`.
- **Floating Dock** — `floatingdock.{h,m}`, `FloatingDockView.swift`.
- **App Switcher Grid** — `appswitchergrid.{h,m}`, `AppSwitcherGridView.swift`.
- **Locked App Previews** — `locked_previews.{h,m}`, `LockedPreviewsView.swift`.
- **Silent Automations** — `silent_automations.{h,m}`, `SilentAutomationsView.swift`.
- **Auto-Close Switcher** — `switcher_autoclose.{h,m}`, `SwitcherAutoCloseView.swift`.
- **CarPlay without Siri** — `carplay_siri.{h,m}`, `CarPlaySiriView.swift`.
- **Gravity Lite** — `gravitylite.{h,m}`, `GravityLiteView.swift`.
- **Axon Lite** — `axonlite.{h,m}`, `AxonLiteView.swift`.
- **Kill All Apps** — `killallapps.{h,m}`, `KillAllAppsView.swift`. Rewritten to use
  runtime ObjC selector probing (no static addresses/hardcoded offsets).
- **SpringBoard Materials** — `sb_materials.{h,m}`, `SpringBoardMaterialsView.swift`.
- **SpringBoard Customizer** — `sbcustomizer.{h,m}`, `SpringBoardCustomizerView.swift`.
- **SpringBoard Tweaks (journaled)** — `CYSpringBoardTweaks.{h,m}`,
  `SpringBoardTweaksView.swift` (app library, icon fly-in, new dots, wake/backlight,
  double-tap lock, lock screen duration, per-tweak undo).
- **Layout Extras** — `CYSpringBoardLayout.{h,m}`, `LayoutExtrasView.swift`.
- **Animation Speed (drag coefficient)** — `CYSpringBoardDrag.{h,m}`,
  `DragCoefficientView.swift`.

### Shared compatibility layer
- `CYRemoteCompat.{h,m}` — minimal `r_*` remote-ObjC helper subset, session
  open/close using lara's `RemoteCall`, logging (`log_user`), file-access shims
  (`cy_prepare_var_rw`, `vnode_apfs_chmod/chown` via lara APFS helpers), and
  `NSUserDefaults` keys for SnowBoard Lite.
- `CYStatusAPI.m` — C-ABI wrappers for all Swift views.
- `CyanideStatusSupport.swift` — `@_silgen_name` bindings and shared Swift helpers.
- `CyanideStatusHubView.swift` — hub NavigationStack with all sections/links and
  readiness guards.

## Build verification

```
xcodebuild -project lara.xcodeproj -scheme lara -configuration Release -sdk iphoneos   -derivedDataPath /private/var/folders/bf/h1qkc_4s2xqfxh4q2xk4wtg40000gn/T/opencode/dd_status   build CODE_SIGNING_ALLOWED=NO
```
Result: **BUILD SUCCEEDED** (arm64e, iPhoneOS 27.2 SDK, deployment target 16.0).
Bundle check: `Themes-iOS6.plist`, `StartDisclosureWithTone.m4a`,
`StopDisclosure.caf` are present in `lara.app`. Added-file scan: zero occurrences
of the banned substring, zero hardcoded address tables, zero edits to shared files.

## Notes / limitations

- Runtime behavior was not tested (no device access in this worktree).
- Status bar overlays and most SpringBoard tweaks require `mgr.rcready` (open
  SpringBoard RemoteCall session). Live overlay refresh runs while its view is open;
  reopening the view restarts the timer.
- File-backed features require `mgr.sbxready` (and `mgr.vfsready` for VFS fallback).
- `cy_sbl_import_archive` extracts archives with the ported SBLArchiveExtractor into
  a temporary directory before importing `IconBundles`.
- Font patching refuses a patched font larger than the system target, matching the
  upstream safety check; the original target is backed up in Documents/Fonts/Originals.
- Tendies restart of PosterBoard uses lara's process list and `kill(SIGKILL)`; if the
  process is not running, it is left to start normally.
- Kill All Apps has no hardcoded offsets; it probes `killApplication:`,
  `terminateWithContext:`, `exitWithReason:` or `_terminate` at runtime and reports
  if none is available.
- Existing lara tweaks (PasscodeView, FontPicker, OTAView, GestaltView, SystemColor,
  CardView, LiquidGlass) are untouched and remain the primary entry points for their
  fully-covered features; the new views add the missing Cyanide extras.
