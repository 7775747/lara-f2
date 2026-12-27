# Fluidity animation-speed port (branch `port/fluid`)

Ported feature/tweak logic and UI only from **Fluidity**
(https://github.com/RomashkaTea/Fluidity, GPL-3.0) to lara-f2. No Fluidity
exploit, kernel read/write, KASLR, worker I/O, offset tables, or RemoteCall
internals were ported. The feature runs entirely on lara's existing
`RemoteCall` primitives (`mgr.sbProc`, the existing SpringBoard RemoteCall
session; `remote_getClass` / `remote_sel` / `remote_msg` / `RemoteCall`
`doStable` / `RemotePointer`).

## Added files

- `lara/classes/fluidity/FluidityAnimationController.swift`
  - `FluidityAnimationSpec`: key lists, speed clamping, number formatting.
  - `FluidityAnimationController`: apply / read / reset state, persistence of
    captured stock values, log accumulation, UI status.
  - `FluidityRemoteSession`: minimal remote-ObjC helper using lara's existing
    `RemoteCall` C helpers. It allocates one small scratch buffer in SpringBoard
    via `doStable(malloc)` and writes strings into it with `RemotePointer`
    (`setString:`), then creates `NSString` with `+stringWithUTF8String:`.
- `lara/views/tweaks/fluidity/FluidityTweakView.swift`
  - lara-style `List` / `Section` / `HeaderLabel` UI with `@ObservedObject mgr`,
    `L()` / `LF()` strings, open/close speed sliders + numeric text fields,
    Enable toggle, Sync Home Screen & Wallpaper toggle, Apply to SpringBoard,
    Reset to Stock, Read Current Values, status row, log sheet, current-value
    disclosure, saved-stock-values section, and RemoteCall status/init row.
  - Settings persist in `UserDefaults` via `@AppStorage`:
    `fluidityEnabled`, `fluidityOpenSpeed`, `fluidityCloseSpeed`,
    `fluiditySyncHome` (defaults: `true`, `0.70`, `0.70`, `true`).
  - Captured stock response strings persist under
    `fluidityBaselineValues` (`[String: String]`), used by Reset.

## Exact SpringBoard logic (matches Fluidity `RCDuoApplyAnimationSpeed`)

Target process: **SpringBoard** (`mgr.sbProc`, initialized by lara with
`rcinit(process: "SpringBoard", migbypass: false)`).

1. Resolve `objc_getClass("SBAppSwitcherDomain")` in SpringBoard.
2. Call `+[SBAppSwitcherDomain rootSettings]`.
3. Call `-[rootSettings valueForKey:@"animationSettings"]` to get
   `SBFluidSwitcherAnimationSettings`.
4. For each base key below, use key path `<key>.response`:
   - Open group (`openSpeed`):
     `homeGestureCenterRowZoomUpSettings`, `homeGestureEdgeRowZoomUpSettings`,
     `zoomUpSettings`, `genieFullScreenCenterRowZoomUpSettings`,
     `genieFullScreenEdgeRowZoomUpSettings`, `genieWindowedZoomUpSettings`,
     `centerZoomSettings`, `launchAppFromSwitcherSettings`,
     `iconFadeInSettings`.
   - Close group (`closeSpeed`):
     `homeGestureBottomRowZoomDownLayoutSettings`,
     `homeGestureBottomRowZoomDownPositionSettings`,
     `homeGestureBottomRowZoomDownScaleSettings`,
     `homeGestureTopRowZoomDownLayoutSettings`,
     `homeGestureTopRowZoomDownPositionSettings`,
     `homeGestureTopRowZoomDownScaleSettings`,
     `homeGestureSmallWidgetZoomDownLayoutSettings`,
     `homeGestureSmallWidgetZoomDownPositionSettings`,
     `homeGestureSmallWidgetZoomDownScaleSettings`,
     `homeGestureMediumWidgetZoomDownLayoutSettings`,
     `homeGestureMediumWidgetZoomDownPositionSettings`,
     `homeGestureMediumWidgetZoomDownScaleSettings`,
     `homeGestureLargeWidgetZoomDownLayoutSettings`,
     `homeGestureLargeWidgetZoomDownPositionSettings`,
     `homeGestureLargeWidgetZoomDownScaleSettings`,
     `iconZoomDownSettings`, `switcherToHomeSettings`,
     `switcherZoomDownIconFadeOutSettings`.
   - Home sync group (`homeSpeed = (openSpeed + closeSpeed) * 0.5`):
     `homeScreenScaleSettings`, `homeScreenOpacitySettings`,
     `wallpaperScaleSettings`, `floatingDockIconFadeSettings`.
     Skipped entirely when `syncHome == false`.
5. Speed clamping (`FluidityAnimationSpec.clampSpeed`): NaN or `<= 0` -> `1.0`;
   `< 0.15` -> `0.15`; `> 3.0` -> `3.0`. Number strings are formatted with
   `%.17g` in POSIX locale, matching Fluidity's `snprintf`.
6. Apply semantics:
   - `enabled == false`: skip entirely (success, no changes).
   - Create `NSDecimalNumber` speed objects with
     `+[NSDecimalNumber decimalNumberWithString:]` from `NSString`
     `+stringWithUTF8String:` strings.
   - For each key path: `-[settings valueForKeyPath:]` -> `-stringValue` ->
     `+[NSDecimalNumber decimalNumberWithString:]` ->
     `-[NSDecimalNumber decimalNumberByDividingBy:]` with the group's speed ->
     `-[settings setValue:forKeyPath:]` with the divided decimal.
   - Missing/nil key paths are skipped (counted in `skipped`), matching
     Fluidity's skip behavior.
   - Stock strings are captured before division for Reset. Partial progress is
     also captured on failure so Reset can restore already-updated keys.
7. Read semantics: same `SBAppSwitcherDomain` -> `rootSettings` ->
   `animationSettings` path; reads every `<key>.response` via `valueForKeyPath:`
   + `stringValue`, returning found/missing counts and displaying values.
8. Reset semantics: restores the saved stock strings through
   `+[NSDecimalNumber decimalNumberWithString:]` + `setValue:forKeyPath:` on the
   same `animationSettings` object, without respring. If no stock values have
   been captured yet, Reset is disabled and the log notes to apply/read once
   or reboot/respring.

No hardcoded offsets, no device/build compatibility gates, no SPTM/AMFI code,
and none of the restricted upstream exploit-name tokens appear in any added
file, comment, or string.

## Required integration snippets (shared files intentionally untouched)

### 1. `lara/views/tweaks/TweaksView.swift`

Add inside the `SpringBoard` section (after `SpringBoard Customizer`):

```swift
NavigationLink("Fluidity", destination: FluidityTweakView(mgr: mgr))
    .disabled(!mgr.rcready)
```

The view itself also shows RemoteCall status and an `Initialize RemoteCall`
button when `mgr.rcready` is false and `mgr.dsready` is true.

### 2. Bridging header

**No `lara-Bridging-Header.h` edit is required.** The implementation is pure
Swift and uses only symbols already exposed by the existing
`#import "RemoteCall.h"` (`remote_getClass`, `remote_sel`, `remote_msg`,
`RemoteCall`, `RemotePointer`, `doStable`). If the logic is later moved to
Objective-C, add `#import "fluidity/FluidityAnimationController.h"` to the
bridging header then.

### 3. Localization keys

All keys below are passed through `L()` / `LF()` or `HeaderLabel` (which calls
`L()`). Add them to `lara/en.lproj/Localizable.strings` (English value = key)
and translate in `lara/zh-Hans.lproj/Localizable.strings` /
`lara/zh-Hant.lproj/Localizable.strings`:

```text
"1.00x = stock. Lower values make app open/close animations slower and smoother; higher values make them faster. Range 0.15x–3.00x. Settings are saved automatically."
"App Animation Speed"
"Applied to SpringBoard (%d updated, %d skipped)."
"Applies live to SpringBoard via RemoteCall without respring. Each apply divides SpringBoard's current response values by the chosen speed; use Reset to restore the stock values captured on first apply."
"Apply"
"Apply to SpringBoard"
"Applying settings…"
"Clear Saved Stock Values"
"Close Animation Speed"
"Disabled — nothing was changed."
"Done"
"Enable"
"Failed: %@"
"Fluidity"
"Fluidity Log"
"Fluidity uses lara's existing SpringBoard RemoteCall session and applies settings live without respring."
"Initialize RemoteCall"
"No Log Yet"
"No saved stock values yet. Apply once to capture them, or reboot/respring."
"Not initialized"
"Open Animation Speed"
"Read Current Values"
"Read SpringBoard values (%d found, %d missing)."
"Read Values"
"Reading SpringBoard values…"
"Ready."
"RemoteCall"
"RemoteCall is not initialized. Initialize SpringBoard RemoteCall first."
"Reset Data"
"Reset to Stock"
"Restored stock values (%d restored, %d skipped)."
"Restoring stock values…"
"Run an apply, reset, or read to generate logs."
"Saved Stock Values"
"Saved stock values cleared."
"SpringBoard RemoteCall"
"SpringBoard Response Values (%d)"
"Status"
"Stock response values are captured the first time you apply or read and are used by Reset to restore SpringBoard without respringing."
"Sync Home Screen & Wallpaper"
"View Log"
```

Suggested zh-Hans / zh-Hant values:

| Key (English) | zh-Hans | zh-Hant |
| --- | --- | --- |
| `1.00x = stock. Lower values make app open/close animations slower and smoother; higher values make them faster. Range 0.15x–3.00x. Settings are saved automatically.` | 1.00x = 默认。数值越低，应用打开/关闭动画越慢越顺滑；数值越高越快。范围 0.15x–3.00x。设置会自动保存。 | 1.00x = 預設。數值越低，App 開啟/關閉動畫越慢越順暢；數值越高越快。範圍 0.15x–3.00x。設定會自動儲存。 |
| `App Animation Speed` | 应用动画速度 | App 動畫速度 |
| `Applied to SpringBoard (%d updated, %d skipped).` | 已应用到 SpringBoard（更新 %d 项，跳过 %d 项）。 | 已套用到 SpringBoard（更新 %d 項，略過 %d 項）。 |
| `Applies live to SpringBoard via RemoteCall without respring. Each apply divides SpringBoard's current response values by the chosen speed; use Reset to restore the stock values captured on first apply.` | 通过 RemoteCall 实时应用到 SpringBoard，无需注销。每次应用会将 SpringBoard 当前的响应值除以所选速度；使用“重置”恢复首次应用时捕获的默认值。 | 透過 RemoteCall 即時套用到 SpringBoard，無需登出。每次套用會將 SpringBoard 目前的回應值除以所選速度；使用「重設」還原首次套用時擷取的預設值。 |
| `Apply` | 应用 | 套用 |
| `Apply to SpringBoard` | 应用到 SpringBoard | 套用到 SpringBoard |
| `Applying settings…` | 正在应用设置… | 正在套用設定… |
| `Clear Saved Stock Values` | 清除已保存的默认值 | 清除已儲存的預設值 |
| `Close Animation Speed` | 关闭动画速度 | 關閉動畫速度 |
| `Disabled — nothing was changed.` | 已禁用——未更改任何内容。 | 已停用——未變更任何內容。 |
| `Done` | 完成 | 完成 |
| `Enable` | 启用 | 啟用 |
| `Failed: %@` | 失败：%@ | 失敗：%@ |
| `Fluidity` | Fluidity | Fluidity |
| `Fluidity Log` | Fluidity 日志 | Fluidity 日誌 |
| `Fluidity uses lara's existing SpringBoard RemoteCall session and applies settings live without respring.` | Fluidity 使用 lara 现有的 SpringBoard RemoteCall 会话，实时应用设置而无需注销。 | Fluidity 使用 lara 現有的 SpringBoard RemoteCall 工作階段，即時套用設定而無需登出。 |
| `Initialize RemoteCall` | 初始化 RemoteCall | 初始化 RemoteCall |
| `No Log Yet` | 暂无日志 | 尚無日誌 |
| `No saved stock values yet. Apply once to capture them, or reboot/respring.` | 尚未保存默认值。请先应用一次以捕获，或重启/注销。 | 尚未儲存預設值。請先套用一次以擷取，或重新啟動/登出。 |
| `Not initialized` | 未初始化 | 未初始化 |
| `Open Animation Speed` | 打开动画速度 | 開啟動畫速度 |
| `Read Current Values` | 读取当前值 | 讀取目前值 |
| `Read SpringBoard values (%d found, %d missing).` | 已读取 SpringBoard 值（找到 %d 项，缺失 %d 项）。 | 已讀取 SpringBoard 值（找到 %d 項，缺少 %d 項）。 |
| `Read Values` | 读取值 | 讀取值 |
| `Reading SpringBoard values…` | 正在读取 SpringBoard 值… | 正在讀取 SpringBoard 值… |
| `Ready.` | 就绪。 | 就緒。 |
| `RemoteCall` | RemoteCall | RemoteCall |
| `RemoteCall is not initialized. Initialize SpringBoard RemoteCall first.` | RemoteCall 未初始化。请先初始化 SpringBoard RemoteCall。 | RemoteCall 未初始化。請先初始化 SpringBoard RemoteCall。 |
| `Reset Data` | 重置数据 | 重設資料 |
| `Reset to Stock` | 重置为默认 | 重設為預設 |
| `Restored stock values (%d restored, %d skipped).` | 已恢复默认值（恢复 %d 项，跳过 %d 项）。 | 已還原預設值（還原 %d 項，略過 %d 項）。 |
| `Restoring stock values…` | 正在恢复默认值… | 正在還原預設值… |
| `Run an apply, reset, or read to generate logs.` | 运行应用、重置或读取以生成日志。 | 執行套用、重設或讀取以產生日誌。 |
| `Saved Stock Values` | 已保存的默认值 | 已儲存的預設值 |
| `Saved stock values cleared.` | 已清除保存的默认值。 | 已清除儲存的預設值。 |
| `SpringBoard RemoteCall` | SpringBoard RemoteCall | SpringBoard RemoteCall |
| `SpringBoard Response Values (%d)` | SpringBoard 响应值（%d） | SpringBoard 回應值（%d） |
| `Status` | 状态 | 狀態 |
| `Stock response values are captured the first time you apply or read and are used by Reset to restore SpringBoard without respringing.` | 首次应用或读取时会捕获默认响应值，重置时会用其恢复 SpringBoard，无需注销。 | 首次套用或讀取時會擷取預設回應值，重設時會用其還原 SpringBoard，無需登出。 |
| `Sync Home Screen & Wallpaper` | 同步主屏幕与壁纸 | 同步主畫面與桌布 |
| `View Log` | 查看日志 | 查看日誌 |

### 4. Credits

Add to `lara/views/app/settings/CreditsView.swift`:

```swift
LinkCreditCell(name: "RomashkaTea", description: "Fluidity animation speed tweak (GPL-3.0)", url: "https://github.com/RomashkaTea") {
    LinkCreditIcon(url: "https://github.com/RomashkaTea.png")
}
```

Attribution / license note: the animation-speed key lists, division algorithm,
UI layout, and defaults are derived from **Fluidity** by RomashkaTea
(https://github.com/RomashkaTea/Fluidity), licensed **GPL-3.0**. lara is
licensed **AGPL-3.0**. This port is a derivative of Fluidity's feature logic;
keep the Fluidity attribution, license notice, and corresponding source
available when distributing builds that include it. The remote-call helper in
`FluidityAnimationController.swift` is original code written for lara on top of
lara's existing `RemoteCall` primitives, not copied from Fluidity's
`remotecall` internals.

## Build verification

- Base branch built clean: Release `iphoneos`, `CODE_SIGNING_ALLOWED=NO`,
  separate derived data path.
- With the two new files in the worktree (and a temporary local link in
  `TweaksView.swift` to defeat whole-module dead stripping), the same build
  succeeded and the binary contained the new markers (`ANIM_SPEED PASS`,
  `SBAppSwitcherDomain`, `animationSettings`, open/close/home key paths,
  `decimalNumberByDividingBy:`, `setValue:forKeyPath:`, `Apply to SpringBoard`).
  The temporary `TweaksView.swift` edit was reverted; shared files remain
  untouched in the commit.
- Restricted upstream exploit-name token check over the added files: zero matches.
