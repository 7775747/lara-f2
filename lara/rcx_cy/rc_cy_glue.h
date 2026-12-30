//
//  rc_cy_glue.h
//  把 Cyanide-terminus 的 remote_objc / QuickLoader 接到 lara 自带的
//  RemoteCall（SpringBoard persistent session，termSession）上的胶水声明。
//

#ifndef rc_cy_glue_h
#define rc_cy_glue_h

#import <stdint.h>
#import <stdbool.h>
#import <stddef.h>
#import <time.h>
#import <Foundation/Foundation.h>

#ifdef __OBJC__

@class RemoteCall;

// Cyanide 的 r_session_* 需要一个 session 对象；lara 只有单一全局
// SpringBoard RemoteCall 会话，这里保留类型让函数签名不变。
@interface RemoteCallSession : NSObject
@end

void qz_rc_set_session(RemoteCall *proc, int pid);
void qz_rc_clear_session(void);
bool qz_rc_session_ready(void);

// remote_objc.h 期望从 Cyanide RemoteCall.h 拿到的函数（此处转发到 lara RemoteCall）
uint64_t do_remote_call_stable(int timeout, const char *name,
                               uint64_t x0, uint64_t x1, uint64_t x2, uint64_t x3,
                               uint64_t x4, uint64_t x5, uint64_t x6, uint64_t x7);
int      remote_call_current_pid(void);
uint64_t remote_call_current_process_generation(void);
bool     remote_call_last_call_ok(void);
uint64_t remote_call_total_calls(void);
bool     remote_call_uses_vphone_bridge(void);
void     remote_call_with_session(RemoteCallSession *session, void (^block)(void));

bool     remote_read(uint64_t src, void *dst, uint64_t size);
uint64_t remote_read64(uint64_t src);
bool     remote_write(uint64_t dst, const void *src, uint64_t size);
bool     remote_write64(uint64_t dst, uint64_t val);
bool     remote_writeStr(uint64_t dst, const char *str);

// 供 QuickLoader 的 JS 桥调用
bool qz_rc_set_frame(uint64_t view, double x, double y, double w, double h);
bool qz_rc_set_double(uint64_t obj, const char *selName, double value);
bool qz_rc_get_bounds(uint64_t obj, double out4[4]);

#endif /* __OBJC__ */

#endif /* rc_cy_glue_h */
