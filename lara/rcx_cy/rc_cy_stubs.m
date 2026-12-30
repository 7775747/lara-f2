//
//  rc_cy_stubs.m
//  Cyanide QuickLoader.m 引用到的少量 Cyanide 侧函数的最小实现。
//

#import <Foundation/Foundation.h>
#import <stdarg.h>
#import <stdio.h>
#import <sys/types.h>
#import "SettingsViewController.h"
#import "RepoTweaks.h"

void log_user(const char *fmt, ...) __attribute__((format(printf, 1, 2)));
void log_write(const char *msg);

void log_user(const char *fmt, ...) {
    char buf[2048];
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(buf, sizeof(buf), fmt, ap);
    va_end(ap);
    fputs(buf, stdout);
    fflush(stdout);
}

// QuickLoader 的 printf 宏会把内容再交给 log_write；stdout 已被 App 的
// globallogger.capture() 接走，这里不需要再写一遍。
void log_write(const char *msg) {
    (void)msg;
}

NSString * const kSettingsQuickLoaderEnabled = @"SettingsQuickLoaderEnabled";
NSString * const kSettingsRepoTweaksEnabled = @"SettingsRepoTweaksEnabled";

void settings_mark_tweak_needs_apply(NSString *key) {
    (void)key;
}

void settings_note_hide_home_bar_respring_pending(void) {
}

NSString *repotweaks_storage_key(NSString *repoURL, NSString *tweakId) {
    return [NSString stringWithFormat:@"RepoTweaks|%@|%@", repoURL ?: @"", tweakId ?: @""];
}

NSString *repotweaks_script_defaults_key(NSString *repoURL, NSString *tweakId) {
    return [NSString stringWithFormat:@"RepoTweaksScript|%@|%@", repoURL ?: @"", tweakId ?: @""];
}

NSString *repotweaks_values_defaults_key(NSString *repoURL, NSString *tweakId) {
    return [NSString stringWithFormat:@"RepoTweaksValues|%@|%@", repoURL ?: @"", tweakId ?: @""];
}

NSString *repotweaks_installed_version_key(NSString *repoURL, NSString *tweakId) {
    return [NSString stringWithFormat:@"RepoTweaksInstalledVersion|%@|%@", repoURL ?: @"", tweakId ?: @""];
}

BOOL repotweaks_cached_script_is_current(NSString *repoURL, NSString *tweakId) {
    (void)repoURL;
    (void)tweakId;
    return YES;
}

int zero_system_file_page(const char *path, off_t offset) {
    (void)path;
    (void)offset;
    return -1;
}
