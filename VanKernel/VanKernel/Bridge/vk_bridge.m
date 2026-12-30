//
//  vk_bridge.m
//  Van-内核 v1.0.0 —— Terminus 内核模块桥接（krw_init + kread/kwrite + 自检辅助）
//

#import <Foundation/Foundation.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <sys/sysctl.h>
#include <zlib.h>

#include "libkrw.h"
#include "offsets.h"
#include "offsets_profile.h"
#include "vk_bridge.h"

static char gVkStatus[256] = "idle";
static int gVkLastRc = 0;
static char gVkLastStep[64] = "-";

int vk_last_rc(void) { return gVkLastRc; }
const char *vk_last_step(void) { return gVkLastStep; }

static void vk_on_progress(double progress, const char *status) {
    (void)progress;
    if (status && status[0]) {
        snprintf(gVkStatus, sizeof(gVkStatus), "%s", status);
    }
}

const char *vk_status_text(void) {
    return gVkStatus;
}

int vk_profile_prepare(void) {
    char machine[64] = {0}, build[64] = {0};
    size_t sz = sizeof(machine);
    if (sysctlbyname("hw.machine", machine, &sz, NULL, 0) != 0 || !machine[0]) return -1;
    sz = sizeof(build);
    if (sysctlbyname("kern.osversion", build, &sz, NULL, 0) != 0 || !build[0]) return -1;

    if (lara_profile_init(machine, build)) return 0;

    NSString *rel = [NSString stringWithFormat:@"qz_profiles/%s_%s.json", machine, build];
    NSString *res = [[NSBundle mainBundle] resourcePath];
    if (!res) return -2;
    NSString *src = [res stringByAppendingPathComponent:rel];
    NSData *d = [NSData dataWithContentsOfFile:src];
    if (!d || d.length < 100) return -2;

    const char *cp = lara_profile_cached_path(machine, build);
    if (!cp || !cp[0]) return -3;
    if (![d writeToFile:[NSString stringWithUTF8String:cp] atomically:YES]) return -4;
    if (!lara_profile_init(machine, build)) return -5;
    return 0;
}

int vk_kernel_start(void) {
    if (!lara_profile_ready()) return -2;
    krw_set_progress_callback(vk_on_progress);
    krw_set_verbose(1);
    krw_set_auto_unload(1);
    snprintf(gVkStatus, sizeof(gVkStatus), "starting");
    int r = -1;
    for (int attempt = 1; attempt <= 3; ++attempt) {
        r = krw_init();
        snprintf(gVkLastStep, sizeof(gVkLastStep), "krw_init[%d]", attempt);
        gVkLastRc = r;
        printf("[vk][step] krw_init attempt=%d rc=%d\n", attempt, r);
        fflush(stdout);
        if (r == 0) break;
        // 失败清理后重试（不用重启）：释放 transport / 回滚队列再重试
        krw_fini();
        usleep(1000000);
    }
    if (r != 0) {
        snprintf(gVkStatus, sizeof(gVkStatus), "krw_init failed %d", r);
        return r;
    }
    snprintf(gVkStatus, sizeof(gVkStatus), "ready");
    return 0;
}

int vk_kernel_ready(void) {
    return krw_ctx()->ready ? 1 : 0;
}

uint64_t vk_kernel_base(void) { return krw_ctx()->kernel_base; }
uint64_t vk_kernel_slide(void) { return krw_ctx()->slide; }
uint64_t vk_static_kernel_base(void) { return gProfileExtra.static_kernel_base; }

uint64_t vk_scratch_cell(void) {
    uint64_t base = gProfileExtra.scratch_base;
    uint64_t size = gProfileExtra.scratch_size;
    uint64_t sb = gProfileExtra.static_kernel_base;
    uint64_t img = gProfileExtra.image_size;
    if (!base || !size || !sb || !img) return 0;
    if (size < 0x2810ULL + 0x40ULL) return 0;
    if (base < sb || base > sb + img) return 0;
    if (size > (sb + img) - base) return 0;
    if (base & 7ULL) return 0;
    return base + krw_ctx()->slide + 0x2810ULL;
}

int vk_carrier_active(void) { return krw_stable_carrier_active(); }

uint64_t vk_kread64(uint64_t addr) {
    uint64_t v = 0;
    int rc = kread64(addr, &v);
    gVkLastRc = rc;
    snprintf(gVkLastStep, sizeof(gVkLastStep), "kread64");
    return v;
}

int vk_kwrite64(uint64_t addr, uint64_t val) {
    int rc = kwrite64(addr, val);
    gVkLastRc = rc;
    snprintf(gVkLastStep, sizeof(gVkLastStep), "kwrite64");
    return rc;
}

int vk_kread64_checked(uint64_t addr, uint64_t *out) {
    int rc = kread64(addr, out);
    gVkLastRc = rc;
    snprintf(gVkLastStep, sizeof(gVkLastStep), "kread64");
    return rc;
}

int vk_kread64_consistent(uint64_t addr, uint64_t *out) {
    uint64_t prev = 0;
    int have = 0;
    for (int i = 0; i < 8; ++i) {
        uint64_t v = 0;
        int rc = kread64(addr, &v);
        gVkLastRc = rc;
        snprintf(gVkLastStep, sizeof(gVkLastStep), "kread64_consistent[%d]", i);
        if (rc == 0) {
            if (have && v == prev) { if (out) *out = v; return 0; }
            prev = v;
            have = 1;
        } else {
            have = 0;
        }
        usleep(2000);
    }
    return -1;
}

int vk_gunzip(const void *src, size_t srclen, void *dst, size_t dstcap, size_t *outLen) {
    if (!src || !dst || !srclen || !dstcap) return -1;
    z_stream zs;
    memset(&zs, 0, sizeof(zs));
    if (inflateInit2(&zs, 16 + MAX_WBITS) != Z_OK) return -2;
    zs.next_in = (Bytef *)src;
    zs.avail_in = (uInt)srclen;
    zs.next_out = (Bytef *)dst;
    zs.avail_out = (uInt)dstcap;
    int rc = inflate(&zs, Z_FINISH);
    size_t n = (size_t)zs.total_out;
    inflateEnd(&zs);
    if (outLen) *outLen = n;
    return rc == Z_STREAM_END ? 0 : -3;
}
