# Cyanide tools port — integration notes

Branch: `port/tools` (based on lara-f2 v1.0.27).

All new code lives under:

- `lara/views/tweaks/cyanide/tools/` — one file per feature/tweak (UI + logic)
- `lara/classes/cyanide_tools/` — shared support (`CyanideToolsSupport.swift`) and
  the launchd `disabled.plist` batch writer (`daemon_plist.m`)

No shared files were modified. The lara target uses a
`PBXFileSystemSynchronizedRootGroup`, so all new Swift/ObjC files are compiled
automatically. `daemon_plist.m` exposes
`bool cy_daemon_plist_apply_json(const char *changes_json)` and is called from
Swift through `@_silgen_name`; no bridging-header edit is needed.

## Attribution / license

Ported feature logic and UI are derived from **Cyanide**
(https://github.com/kolbicz/Cyanide, AGPL-3.0). Both lara and Cyanide are
AGPL-3.0; keep the AGPL-3.0 license and this attribution with any distribution.
JavaScript tweak engine design and documentation come from Cyanide
(JavaScript engine contributed by **@MinePlayer16**). Daemon catalog follows
Nugget's daemon list (leminlimez/Nugget) as credited in Cyanide. Only feature /
tweak logic + UI were ported; no Cyanide exploit, offset table, krw/kexploit,
remotecall internals, SPTM/AMFI handling, or device compatibility gates were
brought over. Everything uses lara's existing primitives (`laramgr` readiness
states, VFS/SBX overwrite, `RemoteCall`, `enable_jit`, `vfs_zeropage`).

## Ported features / files

### JavaScript tweak runners
- `JSTweakParams.swift` — `@param` parser/compiler (switch/text/color/slider/number)
- `JSTweakEngine.swift` — JavaScriptCore runner, GCD timers, lara RemoteCall
  bridge (`log`, `r_class`, `r_sel`, `r_nsstr`, `r_msg2`, `r_msg2_main`,
  `r_responds`, `r_pref_num/str/bool`, allowlisted
  `dz_zero_system_file_page`), per-run generation cancel/stop
- `QuickLoaderStore.swift`, `QuickLoaderView.swift` — local `.js` slot,
  paste/import editor, generated parameter controls, run/stop/clear
- `RepoTweaksStore.swift`, `RepoTweaksView.swift` — HTTPS feed sanitizer,
  bounded fetch/download, cached scripts/values/installed versions, per-tweak
  isolated JS engines, update badges, install/uninstall/run/stop
- `JSTweakDocsView.swift` — “Build a JS Tweak” and “Set Up a Repo” docs with
  copy/share (adapted to lara)

### Installer
- `InstallerModels.swift`, `InstallerCatalog.swift` — package model, static
  catalog (new tools + lara tweak shortcuts), dynamic repo packages
- `InstallerQueue.swift` — install/uninstall queue, state apply, progress log
- `InstallerView.swift`, `InstallerPackageDetailView.swift` — package browser,
  detail, direct-tool destination router
- `InstallerQueueView.swift`, `InstallerProgressView.swift` — queue review and
  activity sheet
- `InstallerSourcesView.swift` — sources tab (add/refresh/delete/browse)

### System / file tools
- `CacheCleanerLogic.swift`, `CacheCleanerView.swift`,
  `CleanerCustomTargets.swift` — app Library/Caches + tmp scan/clean, exact
  CrashReporter roots, custom per-app targets with auto-select, large-cache
  selection
- `DaemonCatalog.swift`, `DaemonPlistStore.swift`, `DaemonManagerView.swift` —
  curated daemon groups (incl. advanced + legacy recovery), staged switches,
  save via VFS overwrite of launchd `disabled.plist`
- `PlistEditorModel.swift`, `PlistEditorView.swift` — structured plist
  viewer/editor with type editing, add/rename/delete, format preservation,
  backup-before-write and reload
- `SystemInfoLogic.swift`, `SystemInfoView.swift` — device/kernel/storage,
  battery via local IOKit with SpringBoard RemoteCall fallback, app size scan
- `HiddenSettingsView.swift` — Nugget-style hidden preference toggles written
  through lara's `setplistvalue`
- `JitCandidatesView.swift` — get-task-allow filtered JIT enabler (uses lara's
  `enable_jit`)
- `KeepAliveManager.swift`, `KeepAliveView.swift` — silent-audio keepalive with
  interruption/route/mediaservices revive (lara's Settings keepalive remains)
- `UpdateChecker.swift`, `UpdateCheckerView.swift` — lara-f2 GitHub release
  check with throttle/skip/snooze
- `AppPickerView.swift` — reusable multi/single app picker
- `FavoritesView.swift`, `SizeAnalyzerView.swift` — File Browser bookmarks and
  folder size analyzer (lara's `SantanderView`/scanner)
- `CyanideToolsView.swift` — hub screen

Deliberately **not** duplicated because lara already ships them: RemoteCall
Customizer (Performance HUD, Debug Overlay, Upside Down), Wallet Card Art
(`CardView`), 3-App Bypass (`AppsView`), App Decrypt (`DecryptView`), JIT
Enabler (`JitView`), VarClean (`VarCleanView`), MobileGestalt (`GestaltView`),
Font Overwrite (`FontPicker`), SystemColor, OTA, Screen Time, Custom Overwrite,
Whitelist, Show Hidden Icons. Installer exposes shortcuts to these screens.

## Integration snippets (optional; shared files untouched)

### 1. Add the hub to `lara/views/tweaks/TweaksView.swift`

Inside the `List` (the existing `.disabled(!mgr.dsready)` applies to all rows):

```swift
Section(header: HeaderLabel(text: "Cyanide Tools", icon: "shippingbox")) {
    NavigationLink("Cyanide Tools", destination: CyanideToolsView())
}
```

Or add individual links with explicit guards:

```swift
Section(header: HeaderLabel(text: "Cyanide Tools", icon: "shippingbox")) {
    NavigationLink("QuickLoader", destination: QuickLoaderView())
        .disabled(!mgr.rcready)
    NavigationLink("RepoTweaks", destination: RepoTweaksView())
        .disabled(!mgr.rcready)
    NavigationLink("Installer", destination: InstallerView())
    NavigationLink("Sources", destination: InstallerSourcesView())
    NavigationLink("Cache Cleaner", destination: CacheCleanerView())
        .disabled(!mgr.sbxready)
    NavigationLink("Daemon Manager", destination: DaemonManagerView())
        .disabled(!mgr.vfsready)
    NavigationLink("System Info", destination: SystemInfoView())
    NavigationLink("Plist Editor", destination: PlistEditorHomeView())
    NavigationLink("Hidden Settings", destination: HiddenSettingsView())
        .disabled(!mgr.sbxready && !mgr.vfsready)
    NavigationLink("JIT Enabler (Enhanced)", destination: JitCandidatesView())
        .disabled(!mgr.sbxready)
    NavigationLink("Keep Alive (Enhanced)", destination: KeepAliveView())
    NavigationLink("Update Checker", destination: UpdateCheckerView())
    NavigationLink("App Picker", destination: AppPickerDemoView())
    NavigationLink("File Browser Favorites", destination: FavoritesView())
    NavigationLink("Folder Size Analyzer", destination: SizeAnalyzerView())
        .disabled(!mgr.sbxready)
}
```

### 2. Optional startup hooks in `lara/lara.swift`

```swift
// Optional: update check on launch (throttled; also has a UI toggle)
UpdateCheckerLogic.shared.checkIfNeeded()

// Optional: resume enabled JS tweaks after an exploit run/foreground reinit
RepoTweaksStore.shared.seedDefaultRepos()
if UserDefaults.standard.bool(forKey: "RepoTweaksEnabled") {
    RepoTweaksStore.shared.runEnabledTweaks()
}
if UserDefaults.standard.bool(forKey: QuickLoaderStore.enabledKey) {
    QuickLoaderStore.runSavedIfAvailable()
}
```

Do not auto-fetch repo feeds at startup unless desired; the UI refreshes only
when the user taps Refresh / Add Source (safe/optional network behavior).

### 3. Optional File Browser integration for `PlistEditorView`

`PlistEditorView(path:)` is a normal SwiftUI destination. From a future
`santanderfileview` change, push it for `.plist` files when desired, e.g.:

```swift
NavigationLink("Open in Plist Editor", destination: PlistEditorView(path: item.path))
```

### 4. Optional localization keys

New UI strings are wrapped in `L(...)` where dynamic. To localize, add matching
keys to `en.lproj/zh-Hans.lproj/zh-Hant.lproj/Localizable.strings`; English
fallback works without edits. Key examples: `"Status"`, `"Parameters"`,
`"Actions"`, `"Installed"`, `"Not installed"`, `"Running"`, `"Stopped"`,
`"Refresh All Sources"`, `"Add Source"`, `"Save Parameters"`, `"Run Script"`,
`"Stop"`, `"Queue"`, `"Cache Cleaner"`, `"Daemon Manager"`, `"System Info"`,
`"Plist Editor"`, `"Hidden Settings"`, `"Keep Alive"`, `"Update Checker"`.

### 5. Credits addition (optional)

Add to `CreditsView.swift` if desired: **kolbicz / Cyanide** — tools, installer,
cleaner, daemon manager, JS tweak runner and plist editor ported (AGPL-3.0);
**MinePlayer16** — JavaScript tweak engine design; **leminlimez / Nugget** —
daemon list reference.

## Build verification

```
xcodebuild -project lara.xcodeproj -scheme lara -configuration Release \
  -sdk iphoneos -derivedDataPath <temp> build CODE_SIGNING_ALLOWED=NO
```

Status: **BUILD SUCCEEDED** (Release, iphoneos, no code signing).
No added file/comments/strings contain the banned legacy exploit name.
