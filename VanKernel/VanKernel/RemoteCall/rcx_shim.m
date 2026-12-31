// tx_* 适配层：把 Terminus Demo 的内核读写接口接到我们的 libkrw 上
#import <Foundation/Foundation.h>
#import "krw.h"
#import "tx_private.h"
#import "libkrw.h"
#import "offsets.h"
#import "offsets_profile.h"

NSString *tx_last_error(void) { return @"tx: see lara.log"; }

BOOL tx_is_ready(void) { return kbase() != 0; }

KRWInfo tx_info(void) {
    KRWInfo i;
    i.kernelSlide = kslide();
    i.kernelBase = kbase();
    return i;
}

static int gTxLastReadRc = 0;
int tx_last_read_rc(void) { return gTxLastReadRc; }

int tx_kreadbuf(uint64_t kaddr, void *output, size_t size) {
    if (size == 0) return KRWStatusOK;
    int rc = kread_buf(kaddr, output, size);
    gTxLastReadRc = rc;
    if (rc != 0) {
        printf("[ov] tx_kreadbuf va=0x%llx size=%zu kread_rc=%d\n",
               (unsigned long long)kaddr, size, rc);
        fflush(stdout);
    }
    return rc == 0 ? KRWStatusOK : KRWStatusPrimitiveFailed;
}

int tx_kwritebuf(uint64_t kaddr, const void *input, size_t size) {
    if (size == 0) return KRWStatusOK;
    return kwrite_buf(kaddr, input, size) == 0 ? KRWStatusOK : KRWStatusPrimitiveFailed;
}

int tx_kwrite64_exact(uint64_t kaddr, uint64_t value) {
    return kwrite64_exact(kaddr, value) == 0 ? KRWStatusOK : KRWStatusPrimitiveFailed;
}

int tx_kwrite64_exact_noreadback(uint64_t kaddr, uint64_t value) {
    return tx_kwrite64_exact(kaddr, value);
}

int tx_kwrite64_observed(uint64_t kaddr, uint64_t value) {
    return tx_kwrite64_exact(kaddr, value);
}

int tx_kmax64(uint64_t kaddr, uint64_t value) {
    uint64_t cur = 0;
    if (kread_buf(kaddr, &cur, 8) != 0) return KRWStatusPrimitiveFailed;
    if (value > cur) return tx_kwrite64_exact(kaddr, value);
    return KRWStatusOK;
}

BOOL tx_uses_socket_carrier(void) { return YES; }
int tx_transport_quiesce(uint32_t timeout_ms) { (void)timeout_ms; return KRWStatusOK; }
int tx_kread_bulk_session_begin(void) { return KRWStatusOK; }
int tx_kread_bulk_session_end(void) { return KRWStatusOK; }
int tx_init(tx_log_block_t logger) { (void)logger; return KRWStatusOK; }
int tx_deinit(void) { return KRWStatusOK; }

int tx_pid_hash_descriptor(uint64_t *address) {
    if (!address) return KRWStatusInvalidArgument;
    uint64_t v = gCarrierOffsets.socket_pid_hash_descriptor;
    if (!v) return KRWStatusNotReady;
    *address = v + kslide();
    return KRWStatusOK;
}

int tx_remotecall_stack_layout(KRWRemoteCallStackLayout *layout) {
    if (!layout) return KRWStatusInvalidArgument;
    memset(layout, 0, sizeof(*layout));
    layout->lockReturn = 1;   // 不用写死的返回地址：让 rc_find_spilled_tro 走「栈上找 dummy TRO 值」的现场量路径
    layout->spillFromFP = -0x48;
    layout->threadMutexOffset = off_thread_mutex_lck_mtx_data;
    layout->threadCtidOffset = off_thread_ctid;
    layout->threadIPCActiveOffset = 0;
    layout->threadASTOffset = off_thread_ast;
    layout->taskExcGuardOffset = off_task_task_exc_guard;
    layout->exceptionActionSize = 0x20;
    return KRWStatusOK;
}
