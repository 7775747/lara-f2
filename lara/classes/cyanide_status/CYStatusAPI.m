//
//  CYStatusAPI.m
//  lara — C-ABI wrappers used by the Swift views for the ported tweaks.
//

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <string.h>
#import <stdlib.h>
#import <stdio.h>

#import "CYRemoteCompat.h"
#import "statbar.h"
#import "nsbar.h"
#import "nicebarlite.h"
#import "livewp.h"
#import "powercuff.h"
#import "location_sim.h"
#import "location_services.h"
#import "fastlockx_lite.h"
#import "stagestrip.h"
#import "floatingdock.h"
#import "appswitchergrid.h"
#import "locked_previews.h"
#import "silent_automations.h"
#import "switcher_autoclose.h"
#import "carplay_siri.h"
#import "gravitylite.h"
#import "axonlite.h"
#import "killallapps.h"
#import "app_switcher.h"
#import "sb_materials.h"
#import "sbcustomizer.h"
#import "CYSpringBoardTweaks.h"
#import "CYSpringBoardDrag.h"
#import "CYSpringBoardLayout.h"
#import "snowboardlite.h"
#import "SBLArchiveExtractor.h"
#import "themer.h"
#import "font_patcher.h"
#import "tendies.h"

#define CY_EXPORT __attribute__((visibility("default")))

static RemoteCall *cy_proc(void *p)
{
    return p ? (__bridge RemoteCall *)p : nil;
}

static bool cy_begin_sb(void *procPtr, bool *owned)
{
    if (owned) *owned = false;
    if (procPtr) {
        cy_set_external_proc(cy_proc(procPtr));
        return true;
    }
    if (init_remote_call("SpringBoard", false) == 0) {
        if (owned) *owned = true;
        return true;
    }
    return false;
}

static void cy_end_sb(bool owned)
{
    if (owned) destroy_remote_call();
}

static void cy_copy_string(char *out, size_t outLen, NSString *s)
{
    if (!out || outLen == 0) return;
    out[0] = '\0';
    if (!s) return;
    const char *u = s.UTF8String;
    if (!u) return;
    strncpy(out, u, outLen - 1);
    out[outLen - 1] = '\0';
}

// ---- Status Bar ---------------------------------------------------------

CY_EXPORT bool cy_statbar_apply(void *proc, bool celsius, bool showNet, bool showCPU, bool showLabels, bool networkOnly)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = statbar_apply_in_session(celsius, showNet, showCPU, showLabels, networkOnly);
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_statbar_stop(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = statbar_stop_in_session();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT void cy_statbar_forget(void) { statbar_forget_remote_state(); }

CY_EXPORT bool cy_nsbar_apply(void *proc, int position)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = nsbar_apply_in_session((NSBarPosition)position);
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_nsbar_stop(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = nsbar_stop_in_session();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT void cy_nsbar_forget(void) { nsbar_forget_remote_state(); }

CY_EXPORT bool cy_nicebarlite_apply(void *proc, const char *json)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    NiceBarLiteConfig config;
    memset(&config, 0, sizeof(config));
    config.celsius = true;
    config.updateMask = 0;
    NSMutableArray<NSString *> *keep = [NSMutableArray array];
    if (json && json[0]) {
        NSData *data = [NSData dataWithBytes:json length:strlen(json)];
        id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        if ([obj isKindOfClass:NSDictionary.class]) {
            NSDictionary *d = obj;
            config.celsius = [d[@"celsius"] boolValue];
            config.updateMask = [d[@"updateMask"] unsignedIntValue];
            config.topSideInsetOffset = [d[@"topSideInsetOffset"] doubleValue];
            config.bottomSideInsetOffset = [d[@"bottomSideInsetOffset"] doubleValue];
            config.topYOffset = [d[@"topYOffset"] doubleValue];
            config.bottomYOffset = [d[@"bottomYOffset"] doubleValue];
            config.centerXOffset = [d[@"centerXOffset"] doubleValue];
            NSArray *slots = [d[@"slots"] isKindOfClass:NSArray.class] ? d[@"slots"] : @[];
            for (int i = 0; i < NiceBarLiteSlotCount && i < (int)slots.count; i++) {
                if (![slots[i] isKindOfClass:NSDictionary.class]) continue;
                NSDictionary *s = slots[i];
                config.slots[i].kind = [s[@"kind"] intValue];
                config.slots[i].systemItem = [s[@"systemItem"] intValue];
                NSString *text = [s[@"customText"] isKindOfClass:NSString.class] ? s[@"customText"] : @"";
                NSString *time = [s[@"timeFormat"] isKindOfClass:NSString.class] ? s[@"timeFormat"] : @"HH:mm";
                NSString *weather = [s[@"weatherText"] isKindOfClass:NSString.class] ? s[@"weatherText"] : @"";
                NSString *lang = [s[@"systemLanguage"] isKindOfClass:NSString.class] ? s[@"systemLanguage"] : @"en";
                [keep addObjectsFromArray:@[text, time, weather, lang]];
                config.slots[i].customText = text.UTF8String;
                config.slots[i].timeFormat = time.UTF8String;
                config.slots[i].weatherText = weather.UTF8String;
                config.slots[i].systemLanguage = lang.UTF8String;
            }
        }
    }
    bool ok = nicebarlite_apply_in_session(config);
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_nicebarlite_stop(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = nicebarlite_stop_in_session();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT void cy_nicebarlite_forget(void) { nicebarlite_forget_remote_state(); }

// ---- Theming ------------------------------------------------------------

CY_EXPORT bool cy_livewp_apply(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = livewp_apply_in_session();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_livewp_stop(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = livewp_stop_in_session();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_livewp_pause(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = livewp_pause_in_session();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_livewp_resume(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = livewp_resume_in_session();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_livewp_repair(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = livewp_repair_in_session();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_livewp_swap(void *proc, const char *path)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    NSString *s = path ? @(path) : nil;
    bool ok = s ? livewp_swap_video_in_session(s) : false;
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT void cy_livewp_forget(void) { livewp_forget_remote_state(); }

CY_EXPORT bool cy_sbl_apply(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = settings_apply_snowboardlite_from_defaults_locked(NSUserDefaults.standardUserDefaults);
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_sbl_stop(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = themer_stop_in_session();
    themer_forget_remote_state();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_sbl_import_folder(const char *path, const char *name, char *errOut, size_t errLen)
{
    if (errOut && errLen) errOut[0] = '\0';
    if (!path || !path[0]) return false;
    NSError *error = nil;
    NSString *display = (name && name[0]) ? @(name) : nil;
    BOOL ok = settings_sbl_import_folder_theme_named([NSURL fileURLWithPath:@(path)], display, @"folder", &error);
    if (!ok) cy_copy_string(errOut, errLen, error.localizedDescription ?: @"Import failed.");
    return ok;
}

CY_EXPORT bool cy_sbl_has_selected(void) { return settings_snowboardlite_has_selected_theme(); }

CY_EXPORT void cy_sbl_selected_name(char *out, size_t outLen)
{
    cy_copy_string(out, outLen, settings_snowboardlite_selected_theme_display_name());
}

// ---- System -------------------------------------------------------------

CY_EXPORT bool cy_powercuff_apply(const char *level)
{
    return powercuff_apply(level ? level : "nominal");
}

CY_EXPORT bool cy_locationsim_apply(double lat, double lon, double alt, double hacc, double vacc,
                                    const char *host, bool launch, bool strict)
{
    LocationSimConfig cfg;
    memset(&cfg, 0, sizeof(cfg));
    cfg.latitude = lat;
    cfg.longitude = lon;
    cfg.altitude = alt;
    cfg.horizontalAccuracy = hacc;
    cfg.verticalAccuracy = vacc;
    cfg.hostProcess = host;
    cfg.launchHost = launch;
    return strict ? locationsim_apply_strict_hosts(&cfg) : locationsim_apply_static(&cfg);
}

CY_EXPORT bool cy_locationsim_stop(const char *host, bool launch, bool strict)
{
    return strict ? locationsim_stop_strict_hosts(host, launch) : locationsim_stop(host, launch);
}

CY_EXPORT int cy_locationservices_enabled(void)
{
    return locationservices_enabled_local();
}

CY_EXPORT bool cy_locationservices_wait(bool enabled, int timeoutMS)
{
    return locationservices_wait_for_state(enabled, timeoutMS);
}

CY_EXPORT int cy_locationservices_set(void *proc, bool enabled, bool viaPrefs)
{
    if (viaPrefs) {
        return (int)locationservices_set_enabled_via_running_preferences(enabled);
    }
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return (int)LSCallNotSent;
    LSCallResult r = locationservices_set_enabled_in_session(enabled);
    cy_end_sb(owned);
    return (int)r;
}

CY_EXPORT void cy_ota_extras_note(int unused) { (void)unused; }

// ---- Experimental / Beta ------------------------------------------------

static FastLockXLiteConfig flx_config(bool pulse, bool unlock, bool blockMusic, bool blockFlash, bool blockLPM, bool diag, double interval)
{
    FastLockXLiteConfig c;
    memset(&c, 0, sizeof(c));
    c.pulseBiometricRetry = pulse;
    c.attemptUnlock = unlock;
    c.blockOnMusic = blockMusic;
    c.blockOnFlashlight = blockFlash;
    c.blockOnLowPowerMode = blockLPM;
    c.diagnosticLogging = diag;
    c.retryIntervalSeconds = interval;
    return c;
}

CY_EXPORT bool cy_fastlockx_probe(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = fastlockx_lite_probe_in_session();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_fastlockx_run(void *proc, bool pulse, bool unlock, bool blockMusic, bool blockFlash, bool blockLPM, bool diag, double interval)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = fastlockx_lite_run_in_session(flx_config(pulse, unlock, blockMusic, blockFlash, blockLPM, diag, interval));
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_fastlockx_always_on(void *proc, bool enable, bool pulse, bool unlock, bool blockMusic, bool blockFlash, bool blockLPM, bool diag, double interval)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = enable ? fastlockx_lite_enable_always_on_in_session(flx_config(pulse, unlock, blockMusic, blockFlash, blockLPM, diag, interval))
                     : fastlockx_lite_disable_always_on_in_session();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_fastlockx_set_active(void *proc, bool active)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = fastlockx_lite_set_always_on_active_in_session(active);
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_fastlockx_attempt_unlock(void *proc, bool diag)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = fastlockx_lite_attempt_unlock_in_session(diag);
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_fastlockx_disable_always_on(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = fastlockx_lite_disable_always_on_in_session();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT void cy_fastlockx_forget(void) { fastlockx_lite_forget_remote_state(); }

CY_EXPORT bool cy_stagestrip_apply(void *proc, int maxSlots)
{
    if (!proc) return false;
    cy_set_external_proc(cy_proc(proc));
    return stagestrip_apply_in_session(maxSlots);
}

CY_EXPORT void cy_stagestrip_start_loop(void) { stagestrip_start_control_loop(); }
CY_EXPORT bool cy_stagestrip_stop(void *proc)
{
    if (proc) cy_set_external_proc(cy_proc(proc));
    return stagestrip_stop_in_session();
}
CY_EXPORT bool cy_stagestrip_running(void) { return stagestrip_control_loop_running(); }
CY_EXPORT void cy_stagestrip_forget(void) { stagestrip_forget_remote_state(); }

CY_EXPORT bool cy_floatingdock_apply(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = floatingdock_apply_in_session();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_floatingdock_stop(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = floatingdock_stop_in_session();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_floatingdock_relayout(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = floatingdock_relayout_in_session();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_floatingdock_has_state(void) { return floatingdock_has_state(); }
CY_EXPORT void cy_floatingdock_forget(void) { floatingdock_forget_remote_state(); }

CY_EXPORT bool cy_appswitchergrid_apply(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = appswitchergrid_apply_in_session();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_appswitchergrid_stop(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = appswitchergrid_stop_in_session();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT void cy_appswitchergrid_forget(void) { appswitchergrid_forget_remote_state(); }

CY_EXPORT bool cy_lockedpreviews_apply(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = lockedpreviews_apply_in_session();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_lockedpreviews_stop(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = lockedpreviews_stop_in_session();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_lockedpreviews_relock_pending(void) { return lockedpreviews_relock_pending(); }
CY_EXPORT void cy_lockedpreviews_forget(void) { lockedpreviews_forget_remote_state(); }

CY_EXPORT int cy_silentautomations_set(void *proc, bool hide)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return (int)SilentAutomationsFailed;
    SilentAutomationsResult r = silentautomations_set_in_session(hide);
    cy_end_sb(owned);
    return (int)r;
}

CY_EXPORT long cy_silentautomations_status(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return -1;
    long r = silentautomations_status_in_session();
    cy_end_sb(owned);
    return r;
}

CY_EXPORT bool cy_autoclose_apply(void *proc, const char *bundleCSV)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    NSMutableArray<NSString *> *ids = [NSMutableArray array];
    if (bundleCSV && bundleCSV[0]) {
        NSString *s = @(bundleCSV);
        for (NSString *part in [s componentsSeparatedByCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]]) {
            if (part.length) [ids addObject:part];
        }
    }
    bool ok = autoclose_apply_in_session(ids);
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_autoclose_stop(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = autoclose_stop_in_session();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT void cy_autoclose_forget(void) { autoclose_forget_remote_state(); }

CY_EXPORT bool cy_carplaysiri_connected(void) { return carplaysiri_connected(); }
CY_EXPORT int cy_carplaysiri_apply(void) { return (int)carplaysiri_apply(); }

CY_EXPORT bool cy_gravitylite_apply(void *proc, const char *json)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    GravityLiteConfig c;
    memset(&c, 0, sizeof(c));
    c.magnitude = 1.0;
    c.bounce = 0.2;
    c.friction = 0.1;
    c.resistance = 0.1;
    c.angularResistance = 0.1;
    c.explosionForce = 1.0;
    if (json && json[0]) {
        NSData *data = [NSData dataWithBytes:json length:strlen(json)];
        id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        if ([obj isKindOfClass:NSDictionary.class]) {
            NSDictionary *d = obj;
            c.includeDock = [d[@"includeDock"] boolValue];
            c.allowsRotation = [d[@"allowsRotation"] boolValue];
            if (d[@"magnitude"]) c.magnitude = [d[@"magnitude"] doubleValue];
            if (d[@"bounce"]) c.bounce = [d[@"bounce"] doubleValue];
            if (d[@"friction"]) c.friction = [d[@"friction"] doubleValue];
            if (d[@"resistance"]) c.resistance = [d[@"resistance"] doubleValue];
            if (d[@"angularResistance"]) c.angularResistance = [d[@"angularResistance"] doubleValue];
            if (d[@"explosionForce"]) c.explosionForce = [d[@"explosionForce"] doubleValue];
        }
    }
    bool ok = gravitylite_apply_in_session(c);
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_gravitylite_stop(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = gravitylite_stop_in_session();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_gravitylite_explosion(void *proc, double force)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = gravitylite_explosion_in_session(force);
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT void cy_gravitylite_forget(void) { gravitylite_forget_remote_state(); }

CY_EXPORT bool cy_axonlite_apply(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = axonlite_apply_in_session();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_axonlite_stop(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = axonlite_stop_in_session();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_axonlite_stop_fast(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = axonlite_stop_in_session_fast();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_axonlite_reset_selection(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = axonlite_reset_selection_in_session();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_axonlite_cache_ready(void) { return axonlite_initial_cache_ready(); }
CY_EXPORT void cy_axonlite_forget(void) { axonlite_forget_remote_state(); }

CY_EXPORT bool cy_killallapps_apply(void *proc, int *outKilled)
{
    if (outKilled) *outKilled = 0;
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    int killed = 0;
    bool ok = killallapps_apply_in_session(&killed);
    if (outKilled) *outKilled = killed;
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT void cy_killallapps_forget(void) { killallapps_forget_remote_state(); }

CY_EXPORT int cy_appswitcher_remove(void *proc, const char *bundleID, double delay)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return (int)ASRemovalNotScheduled;
    ASRemovalResult r = appswitcher_schedule_remove_in_session(bundleID, delay);
    cy_end_sb(owned);
    return (int)r;
}

CY_EXPORT void cy_sbmat_items_json(char *out, size_t outLen)
{
    if (!out || outLen == 0) return;
    out[0] = '\0';
    NSMutableArray *arr = [NSMutableArray array];
    const SBMatItem *items = sbmat_items();
    for (int i = 0; items && items[i].key; i++) {
        [arr addObject:@{
            @"key": @(items[i].key),
            @"title": @(items[i].title ?: items[i].key),
            @"icon": @(items[i].icon ?: "square.fill"),
            @"recipes": @(items[i].recipes ?: ""),
            @"defaultBlur": @(items[i].defaultBlur),
            @"plainTint": @(items[i].plainTint),
        }];
    }
    NSData *data = [NSJSONSerialization dataWithJSONObject:arr options:0 error:nil];
    if (data.length) {
        NSString *s = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
        cy_copy_string(out, outLen, s);
    }
}

CY_EXPORT bool cy_sbmat_apply(void *proc, const char *json, char *whyOut, size_t whyLen)
{
    if (whyOut && whyLen) whyOut[0] = '\0';
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    NSMutableDictionary *config = [NSMutableDictionary dictionary];
    if (json && json[0]) {
        NSData *data = [NSData dataWithBytes:json length:strlen(json)];
        id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        if ([obj isKindOfClass:NSDictionary.class]) {
            for (NSString *key in (NSDictionary *)obj) {
                id v = ((NSDictionary *)obj)[key];
                if (![v isKindOfClass:NSDictionary.class]) continue;
                NSDictionary *d = v;
                NSMutableDictionary *item = [NSMutableDictionary dictionary];
                item[@"mode"] = @([d[@"mode"] intValue]);
                item[@"blur"] = @([d[@"blur"] doubleValue]);
                id color = d[@"color"];
                if ([color isKindOfClass:NSArray.class] && [(NSArray *)color count] >= 4) {
                    item[@"color"] = color;
                } else {
                    item[@"color"] = @[@0.5, @0.5, @0.5, @1.0];
                }
                config[key] = item;
            }
        }
    }
    NSString *why = nil;
    bool ok = sbmat_apply_in_session(config, &why);
    if (!ok) cy_copy_string(whyOut, whyLen, why ?: @"SpringBoard Tools apply failed.");
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_sbcustomizer_apply(void *proc, int dockIcons, int hsCols, int hsRows, bool hideLabels,
                                     bool arrangePages, int firstPageIcons, int otherPageIcons,
                                     bool autoDockApp, const char *dockAppBundleID)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = sbcustomizer_apply_in_session(dockIcons, hsCols, hsRows, hideLabels, arrangePages,
                                            firstPageIcons, otherPageIcons, autoDockApp, dockAppBundleID);
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT int cy_sbcustomizer_hide_labels(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return 0;
    int n = sbcustomizer_hide_home_labels_in_session();
    cy_end_sb(owned);
    return n;
}

CY_EXPORT int cy_sbcustomizer_swizzle_labels_hidden(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return 0;
    int n = sbcustomizer_swizzle_home_labels_hidden();
    cy_end_sb(owned);
    return n;
}

CY_EXPORT int cy_sbcustomizer_restore_labels(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return 0;
    int n = sbcustomizer_restore_home_labels();
    cy_end_sb(owned);
    return n;
}

CY_EXPORT int cy_sbcustomizer_labels_hook_active(void) { return sbcustomizer_home_labels_hook_active(); }
CY_EXPORT void cy_sbcustomizer_forget_hook(void) { sbcustomizer_forget_home_labels_hook_state(); }

CY_EXPORT int cy_sbcustomizer_set_dock_labels(void *proc, bool show, bool mayForce)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return 0;
    int n = sbcustomizer_set_dock_labels_in_session(show, mayForce);
    cy_end_sb(owned);
    return n;
}

CY_EXPORT int cy_sbcustomizer_swizzle_labels_shown(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return 0;
    int n = sbcustomizer_swizzle_labels_shown();
    cy_end_sb(owned);
    return n;
}

// ---- SpringBoard tweaks (journaled) -------------------------------------

CY_EXPORT bool cy_tweaks_apply(void *proc, bool disableAppLibrary, bool disableIconFlyIn,
                               bool zeroWakeAnimation, bool zeroBacklightFade, bool doubleTapToLock)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = cy_tweaks_apply_in_session(disableAppLibrary, disableIconFlyIn, zeroWakeAnimation,
                                         zeroBacklightFade, doubleTapToLock);
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_tweaks_hide_new_app_dots(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = cy_tweak_hide_new_app_dots_in_session();
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_tweaks_undo_pending(int tweak) { return cy_tweak_undo_pending((DSTweak)tweak); }

CY_EXPORT bool cy_tweaks_undo(void *proc, int tweak)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = cy_tweak_undo_in_session((DSTweak)tweak);
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT long long cy_tweaks_read_lockscreen(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return -1;
    long long v = cy_tweak_read_lockscreen_duration_in_session();
    cy_end_sb(owned);
    return v;
}

CY_EXPORT bool cy_tweaks_extend_lockscreen(void *proc, long long seconds)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = cy_tweak_extend_lockscreen_duration_in_session(seconds);
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_drag_apply(void *proc, double coefficient)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = cy_drag_coefficient_apply(coefficient);
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT void cy_layout_prepare(void) { cy_layout_prepare_device_info(); }

CY_EXPORT bool cy_layout_apply(void *proc, double exL, double exR, double exT, double exB,
                               double dockL, double dockR, double homeScale, double dockScale)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = cy_layout_apply_in_session(exL, exR, exT, exB, dockL, dockR, homeScale, dockScale);
    cy_end_sb(owned);
    return ok;
}

CY_EXPORT bool cy_layout_restore(void *proc)
{
    bool owned = false;
    if (!cy_begin_sb(proc, &owned)) return false;
    bool ok = cy_layout_restore_in_session();
    cy_end_sb(owned);
    return ok;
}

// ---- Font patcher / Tendies --------------------------------------------

CY_EXPORT bool cy_fontpatch_adapt_file(const char *targetPath, const char *sourcePath,
                                       char *outPath, size_t outPathLen,
                                       char *noteOut, size_t noteLen)
{
    if (outPath && outPathLen) outPath[0] = '\0';
    if (noteOut && noteLen) noteOut[0] = '\0';
    if (!targetPath || !sourcePath) return false;
    NSData *target = [NSData dataWithContentsOfFile:@(targetPath)];
    NSData *source = [NSData dataWithContentsOfFile:@(sourcePath)];
    if (!target.length || !source.length) {
        cy_copy_string(noteOut, noteLen, @"Could not read the target or source font.");
        return false;
    }
    NSString *why = nil;
    if (!fontpatch_source_usable(target, source, &why)) {
        cy_copy_string(noteOut, noteLen, why ?: @"This font cannot be used.");
        return false;
    }
    NSData *result = nil;
    NSString *note = nil;
    if (fontpatch_needed(target, source)) {
        NSString *err = nil;
        result = fontpatch_adapt(target, source, &err, &note);
        if (!result.length) {
            cy_copy_string(noteOut, noteLen, err ?: @"Font adaptation failed.");
            return false;
        }
    } else {
        result = source;
        note = @"no adaptation needed";
    }
    NSString *tmp = [NSTemporaryDirectory() stringByAppendingPathComponent:
                     [NSString stringWithFormat:@"cy_fontpatch_%@.ttf", NSUUID.UUID.UUIDString]];
    if (![result writeToFile:tmp atomically:YES]) {
        cy_copy_string(noteOut, noteLen, @"Could not write the patched font.");
        return false;
    }
    cy_copy_string(outPath, outPathLen, tmp);
    cy_copy_string(noteOut, noteLen, note ?: @"adapted");
    return true;
}

CY_EXPORT void cy_fontpatch_family(const char *path, char *out, size_t outLen)
{
    if (!path || !path[0]) { if (out && outLen) out[0] = '\0'; return; }
    NSData *data = [NSData dataWithContentsOfFile:@(path)];
    cy_copy_string(out, outLen, data.length ? fontpatch_family_name(data) : nil);
}

CY_EXPORT int cy_tendies_install(const char *path, char *msgOut, size_t msgLen)
{
    if (msgOut && msgLen) msgOut[0] = '\0';
    if (!path || !path[0]) return -1;
    NSUInteger added = 0;
    NSString *message = nil;
    BOOL ok = tendies_install(@[[NSURL fileURLWithPath:@(path)]], &added, &message);
    cy_copy_string(msgOut, msgLen, message ?: (ok ? @"Installed." : @"Install failed."));
    return ok ? (int)added : -1;
}

CY_EXPORT bool cy_tendies_remove_all(char *msgOut, size_t msgLen)
{
    if (msgOut && msgLen) msgOut[0] = '\0';
    NSString *message = nil;
    BOOL ok = tendies_remove(nil, &message);
    cy_copy_string(msgOut, msgLen, message ?: @"Removed.");
    return ok;
}

CY_EXPORT bool cy_tendies_remove_path(const char *path, char *msgOut, size_t msgLen)
{
    if (msgOut && msgLen) msgOut[0] = '\0';
    if (!path || !path[0]) return false;
    NSString *message = nil;
    BOOL ok = tendies_remove(@[@(path)], &message);
    cy_copy_string(msgOut, msgLen, message ?: @"Removed.");
    return ok;
}

CY_EXPORT bool cy_sbl_import_archive(const char *path, const char *name, char *errOut, size_t errLen)
{
    if (errOut && errLen) errOut[0] = '\0';
    if (!path || !path[0]) return false;
    NSString *staging = [NSTemporaryDirectory() stringByAppendingPathComponent:
                         [NSString stringWithFormat:@"sbl-import-%@", NSUUID.UUID.UUIDString]];
    NSError *error = nil;
    if (!SBLExtractArchiveToDirectory([NSURL fileURLWithPath:@(path)], staging, &error)) {
        cy_copy_string(errOut, errLen, error.localizedDescription ?: @"Could not extract the archive.");
        return false;
    }
    NSString *display = (name && name[0]) ? @(name) : [[@(path) lastPathComponent] stringByDeletingPathExtension];
    BOOL ok = settings_sbl_import_folder_theme_named([NSURL fileURLWithPath:staging], display, @"archive", &error);
    [[NSFileManager defaultManager] removeItemAtPath:staging error:nil];
    if (!ok) cy_copy_string(errOut, errLen, error.localizedDescription ?: @"Import failed.");
    return ok;
}

CY_EXPORT void cy_sbl_forget(void) { themer_forget_remote_state(); }
