# Cyanide Home / SpringBoard / Lock Screen port — integration notes

Ported from **Cyanide** by kolbicz (AGPL-3.0, https://github.com/kolbicz/Cyanide),
plus the layout/drag-coefficient tweak logic that Cyanide credits to kolbicz's
upstream tweaks. Only feature/tweak logic and UI were ported. **No Cyanide
exploit, kernel read/write, offsets, RemoteCall implementation, or sandbox
code is included.** Everything runs on lara's existing primitives
(`laramgr.sbProc` / `RemoteCall`, `mgr.vfs*` / `sbx`, `mgr.dsready` / `rcready`
/ `vfsready` / `sbxready` state).

All new files live under two directories and are auto-included by the Xcode
synchronized root group:

- `lara/classes/cyanide_home/` — ObjC/C helpers + one `.m` per tweak/feature
  (`CHRemote`, `CHViewWalk`, `CHJournal`, `CHLayoutExtras`, `CHSBCustomizer`,
  `CHAxonLite`, `CHAppSwitcherGrid`, `CHFloatingDock`, `CHLockedPreviews`,
  `CHCarPlaySiri`, `CHSBMaterials`, `CHSwitcherAutoClose`, `CHGravityLite`,
  `CHDragCoefficient`, `CHDisableAppLibrary`, `CHIconFlyIn`, `CHNewAppDots`,
  `CHWakeAnimation`, `CHBacklightFade`, `CHDoubleTapLock`, `CHLockScreenDuration`).
- `lara/views/tweaks/cyanide/home/` — one Swift view per tweak/feature plus
  `CyanideHomeRuntime.swift` (log callback/session helper) and
  `CyanideHomeTweaksView.swift` (hub with per-view readiness guards).

## Features ported

- **Home Screen**: Home Layout Extras (extra home/dock padding + per-icon
  scaling, iOS 26 transform path + restore); Hide Home Bar (zeroes
  MaterialKit `Assets.car` via lara VFS, with local backup + restore);
  SBCustomizer deltas (page arrangement / first & other page icon capacities,
  auto-move app to Dock, durable Hide Home Labels, Dock labels; grid/dock
  controls are not duplicated, base values are configurable).
- **SpringBoard**: Axon Lite (notification grouping live loop); App Switcher
  Grid; iPad Dock / floating Dock with App Library; SpringBoard Tools
  (CoreMaterial in-memory recipe override: Visible / Color / Disabled);
  Switcher Auto-Close (bundle ID list); Gravity Lite (physics + explosion);
  Drag Coefficient (SpringBoard animation speed); CarPlay without Siri
  (per-connection lift, auto-apply toggle while lara is open, `cyanide://carplay`
  + `lara://carplay` URL handler, Shortcuts AppIntent).
- **Lock Screen**: Locked App Previews; Lock Screen Duration
  (`SBMinimumLockscreenIdleTime`, remote + plist fallback, read/apply/remove);
  Double-Tap to Lock.
- **SpringBoard memory patches** (all journaled with per-tweak undo): Disable
  App Library, Disable Icon Fly-In, Hide New App Dots, Zero Wake Animation,
  Zero Backlight Fade, Double-Tap to Lock, Drag Coefficient.
- **Already in lara, not duplicated**: RemoteCall Customizer (status bar,
  hide labels, home grid, dock columns, floating dock, grid switcher, debug
  overlay, HUD, upside-down), SpringBoard Customizer material files, Liquid
  Glass, dirtyZero, Passcode Theme, Show Hidden Icons, and Cyanide's
  `lara_tools` re-export of lara tools.

## Required integration snippets

### 1. Bridging header — `lara/lara-Bridging-Header.h`

Add after `#import "screentime.h"`:

```objc
#import "classes/cyanide_home/CHome.h"
```

(This exposes the C helpers/types in `CHome.h` to the new Swift views. It was
applied temporarily for the local Release build check and reverted in the
committed tree as requested.)

### 2. Tweaks list — `lara/views/tweaks/TweaksView.swift`

Add a section (or put the link in the existing SpringBoard section). The hub
gates each child view by readiness:

```swift
Section(header: HeaderLabel(text: "Cyanide Home", icon: "house.fill")) {
    NavigationLink("Cyanide Home Tweaks", destination: CyanideHomeTweaksView(mgr: mgr))
        .disabled(!mgr.dsready)
}
```

Per-view guards inside `CyanideHomeTweaksView`:

- SpringBoard RemoteCall views: `.disabled(!mgr.rcready)`
- Hide Home Bar: `.disabled(!mgr.vfsready && !mgr.sbxready)` (apply needs `vfsready`)
- Lock Screen Duration: `.disabled(!mgr.rcready && !mgr.vfsready && !mgr.sbxready)`
- CarPlay without Siri: `.disabled(!mgr.dsready)`

### 3. URL scheme for `cyanide://carplay` / `lara://carplay`

`lara/Info.plist` — add URL types (merge with any existing URL scheme entries):

```xml
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleURLName</key>
        <string>com.roooot.lara.actions</string>
        <key>CFBundleURLSchemes</key>
        <array>
            <string>cyanide</string>
            <string>lara</string>
        </array>
    </dict>
</array>
```

`lara/lara.swift` — forward incoming URLs (for example on the `TabView` or
root view inside `WindowGroup`):

```swift
.onOpenURL { url in
    _ = CyanideHomeURLHandler.handle(url)
}
```

`CyanideHomeURLHandler.handle` accepts `cyanide://carplay` and
`lara://carplay`. Shortcuts AppIntent `CarPlayWithoutSiriIntent` and
`CyanideHomeShortcuts` are auto-discovered from the new Swift file; they
require lara to have live kernel access already (run the exploit once first)
and will not cold-start the exploit.

### 4. Localization keys

The new views use `L()` / `LF()` / `HeaderLabel` / `Alertinator` and standard
SwiftUI `Text`/`NavigationLink` literals. Add the keys below to
`lara/en.lproj/Localizable.strings` (English key = key) and translate for
`zh-Hans.lproj` / `zh-Hant.lproj`. Keys extracted from the added Swift files:

```text
"Add at least one bundle ID." = "Add at least one bundle ID.";
"App Library disabled for this SpringBoard session." = "App Library disabled for this SpringBoard session.";
"Applied. Respring to refresh the Home Screen." = "Applied. Respring to refresh the Home Screen.";
"Apply Auto-Close List" = "Apply Auto-Close List";
"Apply Drag Coefficient" = "Apply Drag Coefficient";
"Apply Duration" = "Apply Duration";
"Apply Layout Extras" = "Apply Layout Extras";
"Apply SBCustomizer Extras" = "Apply SBCustomizer Extras";
"Apply SpringBoard Tools" = "Apply SpringBoard Tools";
"Apply failed or could not verify the coefficient. Check the log." = "Apply failed or could not verify the coefficient. Check the log.";
"Apply failed or was partial. Check the log." = "Apply failed or was partial. Check the log.";
"Applying SBCustomizer extras…" = "Applying SBCustomizer extras…";
"Applying SpringBoard Tools…" = "Applying SpringBoard Tools…";
"Applying drag coefficient…" = "Applying drag coefficient…";
"Applying gravity…" = "Applying gravity…";
"Applying layout…" = "Applying layout…";
"Assets.car restored. Respring to reload the stock home bar." = "Assets.car restored. Respring to reload the stock home bar.";
"Assets.car zeroed. Respring to see the hidden home bar." = "Assets.car zeroed. Respring to see the hidden home bar.";
"Auto-close observers installed." = "Auto-close observers installed.";
"Backing up and zeroing MaterialKit Assets.car…" = "Backing up and zeroing MaterialKit Assets.car…";
"Backlight fade zeroed." = "Backlight fade zeroed.";
"Backup" = "Backup";
"Blur:" = "Blur:";
"CarPlay Process" = "CarPlay Process";
"CarPlay didn't change. Check the log." = "CarPlay didn't change. Check the log.";
"CarPlay isn't connected right now. Apply again while the car shows \\"CarPlay Not Available\\"." = "CarPlay isn't connected right now. Apply again while the car shows \\"CarPlay Not Available\\".";
"CarPlay without Siri" = "CarPlay without Siri";
"CarPlay works without Siri until the car disconnects." = "CarPlay works without Siri until the car disconnects.";
"Clean Up (Restore Stock Dock)" = "Clean Up (Restore Stock Dock)";
"Cleanup was partial; respring restores the stock Dock." = "Cleanup was partial; respring restores the stock Dock.";
"Color" = "Color";
"Could not apply Locked App Previews. Check the log." = "Could not apply Locked App Previews. Check the log.";
"Could not enable the iPad Dock. Check the log." = "Could not enable the iPad Dock. Check the log.";
"Could not install observers. Check the log." = "Could not install observers. Check the log.";
"Could not read the preference." = "Could not read the preference.";
"Creating the iPad Dock…" = "Creating the iPad Dock…";
"Current floor: %lld seconds." = "Current floor: %lld seconds.";
"Current value" = "Current value";
"Disable App Library" = "Disable App Library";
"Disable App Library failed. Check the log." = "Disable App Library failed. Check the log.";
"Disable Icon Fly-In" = "Disable Icon Fly-In";
"Disable Icon Fly-In failed. Check the log." = "Disable Icon Fly-In failed. Check the log.";
"Disabled" = "Disabled";
"Disabling App Library…" = "Disabling App Library…";
"Disabling icon fly-in…" = "Disabling icon fly-in…";
"Dock State" = "Dock State";
"Dock relaid out." = "Dock relaid out.";
"Done." = "Done.";
"Double-Tap to Lock failed. Check the log." = "Double-Tap to Lock failed. Check the log.";
"Double-tap to lock enabled." = "Double-tap to lock enabled.";
"Drag Coefficient" = "Drag Coefficient";
"Drag coefficient applied for this session." = "Drag coefficient applied for this session.";
"Enable Double-Tap to Lock" = "Enable Double-Tap to Lock";
"Enable Grid App Switcher" = "Enable Grid App Switcher";
"Enable iPad Dock" = "Enable iPad Dock";
"Enter a duration of at least 1 second, or use Remove." = "Enter a duration of at least 1 second, or use Remove.";
"Explosion" = "Explosion";
"Failed to write the preference. Check the log." = "Failed to write the preference. Check the log.";
"Failed to zero MaterialKit Assets.car. Check the log." = "Failed to zero MaterialKit Assets.car. Check the log.";
"Failed. Check the log." = "Failed. Check the log.";
"Gravity applied. Tap Explosion or Stop." = "Gravity applied. Tap Explosion or Stop.";
"Gravity could not be applied. Check the log." = "Gravity could not be applied. Check the log.";
"Gravity stopped; icon positions restored." = "Gravity stopped; icon positions restored.";
"Hide Home Bar" = "Hide Home Bar";
"Hide New App Dots" = "Hide New App Dots";
"Hide New App Dots failed or was partial. Check the log." = "Hide New App Dots failed or was partial. Check the log.";
"Hiding new app dots…" = "Hiding new app dots…";
"Home screen label hook restored." = "Home screen label hook restored.";
"Icon fly-in disabled for this session." = "Icon fly-in disabled for this session.";
"Initialize RemoteCall on SpringBoard first (Applying tab)." = "Initialize RemoteCall on SpringBoard first (Applying tab).";
"Installing double-tap recognizers…" = "Installing double-tap recognizers…";
"Kernel access is not ready. Open lara, run the exploit once, then try again." = "Kernel access is not ready. Open lara, run the exploit once, then try again.";
"Kernel access is not ready. Run the exploit first." = "Kernel access is not ready. Run the exploit first.";
"Layout applied. On iOS 26+ the transform may reset after rotation or a page swipe." = "Layout applied. On iOS 26+ the transform may reset after rotation or a page swipe.";
"Layout apply failed. Check the log." = "Layout apply failed. Check the log.";
"Lift CarPlay Lock-out" = "Lift CarPlay Lock-out";
"Lifting the CarPlay Siri lock-out…" = "Lifting the CarPlay Siri lock-out…";
"Locked app previews hidden again." = "Locked app previews hidden again.";
"Locked app previews restored." = "Locked app previews restored.";
"Locking app previews again…" = "Locking app previews again…";
"New app dots hidden for this session." = "New app dots hidden for this session.";
"No backup found." = "No backup found.";
"No dock icon views were changed." = "No dock icon views were changed.";
"No hook to restore in this SpringBoard session." = "No hook to restore in this SpringBoard session.";
"Operation failed or is unavailable on this SpringBoard build." = "Operation failed or is unavailable on this SpringBoard build.";
"Preference written. Respring to apply." = "Preference written. Respring to apply.";
"Read Current Value" = "Read Current Value";
"Registering exit observers…" = "Registering exit observers…";
"Relaying out iPad Dock…" = "Relaying out iPad Dock…";
"Relayout Dock" = "Relayout Dock";
"Relayout did not complete." = "Relayout did not complete.";
"RemoteCall Not Ready" = "RemoteCall Not Ready";
"Remove (Restore Stock)" = "Remove (Restore Stock)";
"Removing observers…" = "Removing observers…";
"Reset All to Visible" = "Reset All to Visible";
"Reset Selection to All" = "Reset Selection to All";
"Reset failed." = "Reset failed.";
"Reset to Visible. Tap Apply to restore Apple's recipes." = "Reset to Visible. Tap Apply to restore Apple's recipes.";
"Restore Assets.car" = "Restore Assets.car";
"Restore Home Labels" = "Restore Home Labels";
"Restore Stock (1.00)" = "Restore Stock (1.00)";
"Restore Stock Layout" = "Restore Stock Layout";
"Restore Stock Switcher" = "Restore Stock Switcher";
"Restore failed. Check the log." = "Restore failed. Check the log.";
"Restoring MaterialKit Assets.car from backup…" = "Restoring MaterialKit Assets.car from backup…";
"Restoring locked app previews…" = "Restoring locked app previews…";
"Restoring stock layout…" = "Restoring stock layout…";
"Restoring the stock Dock…" = "Restoring the stock Dock…";
"Running (tick %d), waiting for Notification Center." = "Running (tick %d), waiting for Notification Center.";
"Running (tick %d)." = "Running (tick %d).";
"Running. Keep lara in the foreground." = "Running. Keep lara in the foreground.";
"Selection reset to All." = "Selection reset to All.";
"Shortcuts action: \\"CarPlay without Siri\\" (requires lara already running with kernel access)." = "Shortcuts action: \\"CarPlay without Siri\\" (requires lara already running with kernel access).";
"Show Locked App Previews" = "Show Locked App Previews";
"SpringBoard Tools applied. Respring to restore Apple's recipes." = "SpringBoard Tools applied. Respring to restore Apple's recipes.";
"Stock" = "Stock";
"Stock (no floor set)." = "Stock (no floor set).";
"Stock Dock restored." = "Stock Dock restored.";
"Stock layout restored." = "Stock layout restored.";
"Stop (Keep Cards)" = "Stop (Keep Cards)";
"Stop (Lock Previews Again)" = "Stop (Lock Previews Again)";
"Stop did not complete." = "Stop did not complete.";
"Stop did not complete. Respring to restore the default." = "Stop did not complete. Respring to restore the default.";
"Stop failed." = "Stop failed.";
"Stopped." = "Stopped.";
"Stopping gravity…" = "Stopping gravity…";
"Stopping…" = "Stopping…";
"Switcher cards are kept again." = "Switcher cards are kept again.";
"This iOS version has no CarPlay Siri check. Nothing changed." = "This iOS version has no CarPlay Siri check. Nothing changed.";
"URL: cyanide://carplay or lara://carplay" = "URL: cyanide://carplay or lara://carplay";
"Undo" = "Undo";
"Undo (Remove Recognizers)" = "Undo (Remove Recognizers)";
"Undo (Restore App Library)" = "Undo (Restore App Library)";
"Undo Journaled Change" = "Undo Journaled Change";
"Undo completed." = "Undo completed.";
"Undo completed. Respring if the App Library page is still hidden." = "Undo completed. Respring if the App Library page is still hidden.";
"Undoing Disable App Library…" = "Undoing Disable App Library…";
"Updated %d dock icon label(s)." = "Updated %d dock icon label(s).";
"VFS is not ready." = "VFS is not ready.";
"VFS must be initialized (vfsready) to zero the file page." = "VFS must be initialized (vfsready) to zero the file page.";
"Visible" = "Visible";
"Wake animation zeroed." = "Wake animation zeroed.";
"Zero Backlight Fade" = "Zero Backlight Fade";
"Zero Backlight Fade failed. Check the log." = "Zero Backlight Fade failed. Check the log.";
"Zero Wake Animation" = "Zero Wake Animation";
"Zero Wake Animation failed. Check the log." = "Zero Wake Animation failed. Check the log.";
"Zeroing backlight fade…" = "Zeroing backlight fade…";
"Zeroing wake animation…" = "Zeroing wake animation…";
"iPad Dock enabled for this session." = "iPad Dock enabled for this session.";
```

Section titles / navigation titles / footer descriptions in the new views are
plain SwiftUI string literals and are localized through the normal
`Localizable.strings` lookup; add them to the same catalogs if translated.

### 5. Credits

- **Cyanide** by kolbicz — https://github.com/kolbicz/Cyanide — AGPL-3.0.
  Ported tweaks/UI: Axon Lite, SBCustomizer, Layout Extras, Drag Coefficient,
  App Switcher Grid, iPad Dock, Locked App Previews, CarPlay without Siri,
  SpringBoard Tools, Lock Screen Duration, Switcher Auto-Close, Gravity Lite,
  Disable App Library / Icon Fly-In / New App Dots / Wake Animation /
  Backlight Fade / Double-Tap to Lock, Hide Home Bar, shared remote-ObjC helper
  layer and view-walk helper.
- Upstream layout spacing/scaling and drag-coefficient tweak logic credited by
  Cyanide to kolbicz's upstream tweaks (used with attribution per upstream).
- lara's existing primitives/UI conventions (ruter / lara team).

## Behavior / safety notes

- All SpringBoard memory patches use lara's `mgr.sbProc` RemoteCall and the
  journal in `CHJournal.m` (UserDefaults key `LaraCHUndo`). Apply/Undo is per
  SpringBoard process/boot; a respring clears all patches.
- Live-loop views (Axon Lite, Gravity Lite) need lara in the foreground
  because lara's lifecycle teardown destroys the SpringBoard RemoteCall when
  the app leaves the foreground. Stop/onDisappear attempts cleanup first.
- Hide Home Bar backs up `MaterialKit.framework/Assets.car` to
  `Documents/CH_MaterialKit_Assets.car.backup` before zeroing and can restore
  from that backup.
- CarPlay without Siri attaches to the running `CarPlay` process with a fresh
  lara `RemoteCall` for the current connection only; Siri itself stays off.
  Auto-apply is opt-in and only runs while lara is open and kernel access is
  ready.
- SpringBoard Tools stores its config in `UserDefaults` under
  `CYSpringBoardToolsConfig` (same key as Cyanide) and applies in SpringBoard
  memory until respring.

## Build check

Verified in the isolated worktree on branch `port/home` with:

```bash
xcodebuild -project lara.xcodeproj -scheme lara -configuration Release \
  -sdk iphoneos -derivedDataPath <temp>/ch_home_dd build CODE_SIGNING_ALLOWED=NO
```

Result: `** BUILD SUCCEEDED **` with the temporary bridging-header import
above (reverted before commit so shared files stay untouched). No added file
contains the forbidden upstream project token.
