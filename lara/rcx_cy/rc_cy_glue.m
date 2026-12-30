//
//  rc_cy_glue.m
//  remote_objc / QuickLoader -> lara RemoteCall(SpringBoard termSession) 的胶水。
//

#import "rc_cy_glue.h"
#import "../kexploit/TaskRop/RemoteCall.h"
#import "remote_objc.h"
#import <dlfcn.h>
#import <pthread.h>
#import <string.h>
#import <UIKit/UIKit.h>

// 在 TaskRop/RemoteCall.m 里维护的「最近一次 termSession 调用是否真的完成」。
extern int rc_term_last_call_ok(void);

@implementation RemoteCallSession
@end

static RemoteCall *gQzRCSession = nil;
static int gQzRCSessionPid = 0;
static uint64_t gQzRCSessionGeneration = 0;
static uint64_t gQzRCCallCount = 0;
static __thread bool tQzRCLastCallOK = false;

void qz_rc_set_session(RemoteCall *proc, int pid) {
    gQzRCSession = proc;
    gQzRCSessionPid = pid;
    gQzRCSessionGeneration = ((uint64_t)(uint32_t)pid << 32) | 0x51ULL;
    if (gQzRCSessionGeneration == 0) gQzRCSessionGeneration = 1;
    printf("[QZRC] session set pid=%d proc=%p\n", pid, (__bridge void *)proc);
    fflush(stdout);
}

void qz_rc_clear_session(void) {
    gQzRCSession = nil;
    gQzRCSessionPid = 0;
    gQzRCSessionGeneration = 0;
    printf("[QZRC] session cleared\n");
    fflush(stdout);
}

bool qz_rc_session_ready(void) {
    return gQzRCSession != nil && gQzRCSessionPid > 0;
}

uint64_t do_remote_call_stable(int timeout, const char *name,
                               uint64_t x0, uint64_t x1, uint64_t x2, uint64_t x3,
                               uint64_t x4, uint64_t x5, uint64_t x6, uint64_t x7) {
    tQzRCLastCallOK = false;
    __sync_fetch_and_add(&gQzRCCallCount, 1);
    RemoteCall *proc = gQzRCSession;
    if (!proc || !name || !name[0]) return 0;
    void *fn = dlsym(RTLD_DEFAULT, name);
    if (!fn) {
        printf("[QZRC] dlsym miss: %s\n", name);
        fflush(stdout);
        return 0;
    }
    uint64_t args[8] = { x0, x1, x2, x3, x4, x5, x6, x7 };
    uint64_t ret = (uint64_t)[proc doRemoteCallStableWithTimeout:timeout
                                                    functionName:(char *)name
                                                 functionPointer:fn
                                                            args:args
                                                        argCount:8];
    tQzRCLastCallOK = (rc_term_last_call_ok() != 0);
    return ret;
}

int remote_call_current_pid(void) { return gQzRCSessionPid; }
uint64_t remote_call_current_process_generation(void) { return gQzRCSessionGeneration; }
bool remote_call_last_call_ok(void) { return tQzRCLastCallOK; }
uint64_t remote_call_total_calls(void) { return gQzRCCallCount; }
bool remote_call_uses_vphone_bridge(void) { return false; }

void remote_call_with_session(RemoteCallSession *session, void (^block)(void)) {
    (void)session;
    if (block) block();
}

bool remote_read(uint64_t src, void *dst, uint64_t size) {
    RemoteCall *proc = gQzRCSession;
    if (!proc) return false;
    return [proc remoteRead:src to:dst size:size] ? true : false;
}

uint64_t remote_read64(uint64_t src) {
    RemoteCall *proc = gQzRCSession;
    if (!proc) return 0;
    return [proc remoteRead64From:src];
}

bool remote_write(uint64_t dst, const void *src, uint64_t size) {
    RemoteCall *proc = gQzRCSession;
    if (!proc) return false;
    return [proc remote_write:dst from:src size:size] ? true : false;
}

bool remote_write64(uint64_t dst, uint64_t val) {
    RemoteCall *proc = gQzRCSession;
    if (!proc) return false;
    return [proc remote_write64:dst value:val] ? true : false;
}

bool remote_writeStr(uint64_t dst, const char *str) {
    RemoteCall *proc = gQzRCSession;
    if (!proc) return false;
    return [proc remote_write:dst string:str] ? true : false;
}

// [view setFrame:CGRect]：走 remote_objc 的 NSInvocation 缓存路径（32 字节参数）。
bool qz_rc_set_frame(uint64_t view, double x, double y, double w, double h) {
    if (!view) return false;
    CGRect rect = CGRectMake(x, y, w, h);
    r_msg2_main_raw(view, "setFrame:", &rect, sizeof(rect), NULL, 0, NULL, 0, NULL, 0);
    return r_last_main_ok();
}

// 带 CGFloat/double 参数的 main-thread setter（如 setWindowLevel: / setBorderWidth:）
bool qz_rc_set_double(uint64_t obj, const char *selName, double value) {
    if (!obj || !selName || !selName[0]) return false;
    r_msg2_main_raw(obj, selName, &value, sizeof(value), NULL, 0, NULL, 0, NULL, 0);
    return r_last_main_ok();
}

// 读 CGRect 属性（如 -bounds）
bool qz_rc_get_bounds(uint64_t obj, double out4[4]) {
    if (!obj || !out4) return false;
    double buf[4] = { 0, 0, 0, 0 };
    if (!r_msg2_main_struct_ret(obj, "bounds", buf, sizeof(buf),
                                NULL, 0, NULL, 0, NULL, 0, NULL, 0)) return false;
    memcpy(out4, buf, sizeof(buf));
    return true;
}
