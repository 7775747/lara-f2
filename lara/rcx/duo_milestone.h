#import <Foundation/Foundation.h>

#import "krw.h"
#import "duo_worker_io.h"

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT BOOL tx_duo_remotecall_milestone_is_supported(void);

// A failed worker request must not fall back to controller-local kernel I/O.
FOUNDATION_EXPORT BOOL tx_duo_attach_worker_io(
    RCDuoWorkerIO *io, NSError **error);
FOUNDATION_EXPORT void tx_duo_detach_worker_io(void);
FOUNDATION_EXPORT BOOL tx_duo_worker_io_quarantined(void);

FOUNDATION_EXPORT BOOL tx_duo_remote_call(
    void (^ _Nullable progress)(NSInteger stage),
    tx_log_block_t _Nullable logger,
    NSError **error);

// Runs only the cross-process getpid call and restores the target. It does
// not create the visual overlay. `remotePID` receives SpringBoard's PID.
FOUNDATION_EXPORT BOOL tx_duo_getpid(
    pid_t *remotePID,
    tx_log_block_t _Nullable logger,
    NSError **error);

// 非主线程（线程表第二个线程）变体：让 session 不挂主线程（Cyanide targetNonMain 选法）。
FOUNDATION_EXPORT BOOL tx_duo_remote_call_nonmain(
    void (^ _Nullable progress)(NSInteger stage),
    tx_log_block_t _Nullable logger,
    NSError **error);
FOUNDATION_EXPORT BOOL tx_duo_getpid_nonmain(
    pid_t *remotePID,
    tx_log_block_t _Nullable logger,
    NSError **error);

NS_ASSUME_NONNULL_END
