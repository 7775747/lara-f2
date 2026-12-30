#import <Foundation/Foundation.h>
#import "remotecall.h"
#import "rc_compat.h"
#import "bulk_session_lease.h"

int qz_term_overlay_run(void) {
    if (!rc_compat_init()) { printf("[rcx] rc_compat_init 失败（layout 没就绪）\n"); fflush(stdout); return -10; }
    NSString *err = nil;
    if (!RCBulkSessionBegin(&err)) {
        printf("[rcx] bulk session begin 失败: %s\n", err ? err.UTF8String : "?");
        fflush(stdout);
        return -11;
    }
    int st = rc_run(^(NSInteger stage) {
        printf("[rcx] stage=%ld\n", (long)stage);
        fflush(stdout);
    });
    RCBulkSessionEnd(&err);
    printf("[rcx] rc_run 返回 %d\n", st);
    fflush(stdout);
    return st;
}
