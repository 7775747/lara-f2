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
#include <strings.h>
#include <string.h>
#include "vk_bridge.h"

// libkrw.m 导出的进程 pmap 读（lara krw_bridge.h 里的声明，这里本地声明）
extern int krw_pid_read_in_pmap(uint64_t pmap, uint64_t va, void *out, size_t len);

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

int vk_kernel_stop(void) {
    int wasReady = krw_ctx()->ready ? 1 : 0;
    krw_fini();
    gVkLastRc = 0;
    snprintf(gVkLastStep, sizeof(gVkLastStep), "vk_kernel_stop");
    printf("[vk][exit] vk_kernel_stop was_ready=%d krw_fini done\n", wasReady);
    fflush(stdout);
    return 0;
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


// ---------------------------------------------------------------------------
// v1.0.4 读取层：allproc → 和平精英进程 → pmap → 读游戏内存
// ---------------------------------------------------------------------------
static int gVkGamePid = -1;
static uint64_t gVkGamePmap = 0;
static uint64_t gVkGameBase = 0;

void vk_game_reset(void) { gVkGamePid = -1; gVkGamePmap = 0; gVkGameBase = 0; }

int vk_game_proc_find(void) {
    uint64_t ap = ksym("allproc");
    if (!ap) return -1;
    uint64_t p = 0;
    if (kread64(ap, &p) != 0 || !p) return -1;
    for (int i = 0; i < 1024; ++i) {
        if (!lara_profile_is_kptr(p)) break;
        char nm[33];
        memset(nm, 0, sizeof(nm));
        if (kread_buf(p + off_proc_p_name, nm, 16) != 0) break;
        if (nm[0] && strcasestr(nm, "shadowtracker")) {
            uint32_t pid = 0;
            if (kread32(p + off_proc_p_pid, &pid) == 0 && pid > 0) {
                gVkGamePid = (int)pid;
                return gVkGamePid;
            }
        }
        uint64_t nxt = 0;
        if (kread64(p + off_proc_p_list_le_next, &nxt) != 0) break;
        nxt = lara_profile_preserve_ptr(nxt);
        if (!nxt || nxt == p || !lara_profile_is_kptr(nxt)) break;
        p = nxt;
    }
    return -1;
}

static uint64_t vk_find_proc_by_pid(int want);
uint64_t vk_game_pmap(void) {
    if (!gVkGamePmap) {
        if (gVkGamePid < 0 && vk_game_proc_find() < 0) return 0;
        uint64_t proc = vk_find_proc_by_pid(gVkGamePid);
        if (!proc) return 0;
        uint64_t procro = 0, task = 0, map = 0, pmap = 0;
        if (kread64(proc + off_proc_p_proc_ro, &procro) != 0) return 0;
        procro = lara_profile_preserve_ptr(procro);
        if (kread64(procro + off_proc_ro_pr_task, &task) != 0) return 0;
        task = lara_profile_preserve_ptr(task);
        if (kread64(task + off_task_map, &map) != 0) return 0;
        map = lara_profile_preserve_ptr(map);
        if (kread64(map + gProfileExtra.vm_map_pmap, &pmap) != 0) return 0;
        pmap = lara_profile_preserve_ptr(pmap);
        if (!pmap) return 0;
        gVkGamePmap = pmap;
    }
    return gVkGamePmap;
}

static uint64_t vk_find_proc_by_pid(int want) {
    uint64_t ap = ksym("allproc");
    if (!ap) return 0;
    uint64_t p = 0;
    if (kread64(ap, &p) != 0 || !p) return 0;
    for (int i = 0; i < 1024; ++i) {
        if (!lara_profile_is_kptr(p)) break;
        uint32_t pid = 0;
        if (kread32(p + off_proc_p_pid, &pid) == 0 && (int)pid == want) return p;
        uint64_t nxt = 0;
        if (kread64(p + off_proc_p_list_le_next, &nxt) != 0) break;
        nxt = lara_profile_preserve_ptr(nxt);
        if (!nxt || nxt == p || !lara_profile_is_kptr(nxt)) break;
        p = nxt;
    }
    return 0;
}

int vk_game_read(uint64_t va, void *buf, size_t len) {
    uint64_t pm = vk_game_pmap();
    if (!pm || !buf) return -1;
    return krw_pid_read_in_pmap(pm, va, buf, len);
}

uint64_t vk_game_read64(uint64_t va) {
    uint64_t v = 0;
    if (vk_game_read(va, &v, 8) != 0) return 0;
    return v;
}

// 游戏主程序 base：在 vm_map 里找 0xfeedfacf 的 Mach-O 头（主 image 是 64-bit mach-o）
uint64_t vk_game_base(void) {
    if (gVkGameBase) return gVkGameBase;
    if (gVkGamePid < 0 && vk_game_proc_find() < 0) return 0;
    uint64_t pm = vk_game_pmap();
    if (!pm) return 0;
    // 走 game proc 的 vm_map entry 链表：先取 task→vm_map→hdr→links
    uint64_t proc = 0;
    {
        uint64_t ap = ksym("allproc");
        uint64_t p = 0;
        if (ap && kread64(ap, &p) == 0 && p) {
            for (int i = 0; i < 1024 && lara_profile_is_kptr(p); ++i) {
                char nm[33]; memset(nm, 0, sizeof nm);
                if (kread_buf(p + off_proc_p_name, nm, 16) != 0) break;
                uint32_t pid = 0;
                kread32(p + off_proc_p_pid, &pid);
                if (nm[0] && strcasestr(nm, "shadowtracker") && (int)pid == gVkGamePid) { proc = p; break; }
                uint64_t nxt = 0;
                if (kread64(p + off_proc_p_list_le_next, &nxt) != 0) break;
                nxt = lara_profile_preserve_ptr(nxt);
                if (!nxt || nxt == p || !lara_profile_is_kptr(nxt)) break;
                p = nxt;
            }
        }
    }
    if (!proc) return 0;
    uint64_t procro = 0;
    if (kread64(proc + off_proc_p_proc_ro, &procro) != 0) return 0;
    uint64_t task = 0;
    if (kread64(procro + off_proc_ro_pr_task, &task) != 0) return 0;
    uint64_t map = 0;
    if (kread64(task + off_task_map, &map) != 0 || !map) return 0;
    uint64_t hdr = 0;
    if (kread64(map + off_vm_map_hdr, &hdr) != 0) return 0;
    uint64_t ent = hdr;
    for (int i = 0; i < 4096 && ent; ++i) {
        uint64_t start = 0, end = 0;
        if (kread64(ent + 0x10, &start) != 0 || kread64(ent + 0x18, &end) != 0) break;
        if (start >= 0x100000000ULL && end > start && (end - start) >= 0x8000 && (end - start) <= 0x20000000ULL) {
            uint32_t magic = 0;
            if (vk_game_read(start, &magic, 4) == 0 && magic == 0xfeedfacf) {
                gVkGameBase = start;
                return start;
            }
        }
        uint64_t nxt = 0;
        if (kread64(ent + off_vm_map_entry_links_next, &nxt) != 0) break;
        ent = nxt;
    }
    return 0;
}


// v1.1.4: stdout/stderr → 文件（[ov]/[vk][step]/script_read 等行都能在复制日志里看到）
static char gVkLogPath[512] = {0};
void vk_log_capture_init(const char *path) {
    if (!path || !*path) return;
    snprintf(gVkLogPath, sizeof(gVkLogPath), "%s", path);
    FILE *f = freopen(gVkLogPath, "a", stdout);
    if (f) { setvbuf(f, NULL, _IONBF, 0); dup2(fileno(f), fileno(stderr)); }
}
int vk_log_capture_tail(char *buf, int cap) {
    if (!buf || cap <= 1 || !gVkLogPath[0]) return 0;
    buf[0] = 0;
    int fd = open(gVkLogPath, O_RDONLY);
    if (fd < 0) return 0;
    off_t sz = lseek(fd, 0, SEEK_END);
    off_t start = sz > (off_t)(cap - 1) ? sz - (off_t)(cap - 1) : 0;
    lseek(fd, start, SEEK_SET);
    int n = (int)read(fd, buf, (size_t)(cap - 1));
    close(fd);
    if (n < 0) n = 0;
    buf[n] = 0;
    return n;
}
