#import <Foundation/Foundation.h>
#import <stdint.h>
#import <string.h>
#import <stdlib.h>
#import <unistd.h>
#import <mach/mach.h>

#import "krw.h"

/// Binds the legacy RemoteCall helpers to the live layout that
/// RCDemoResolveTarget already proved for this boot.
BOOL rc_compat_init(void);

int rcx_kreadbuf(uint64_t va, void *out, size_t len);
uint64_t rcx_kread64(uint64_t va);
uint32_t rcx_kread32(uint64_t va);
uint8_t rcx_kread8(uint64_t va);
uint16_t rcx_kread16(uint64_t va);
uint64_t rcx_kread_ptr(uint64_t va);
uint64_t rcx_kread_smrptr(uint64_t va);
uint64_t rcx_kvtophys(uint64_t va);

uint64_t rcx_proc_self(void);
uint64_t rcx_proc_task(uint64_t proc);
uint64_t rcx_task_self(void);
uint64_t rcx_task_get_ipc_port_object(uint64_t task, mach_port_t port);
uint64_t rcx_task_get_ipc_port_kobject(uint64_t task, mach_port_t port);

void rcx_jbinfo_initialize_boot_constants(void);
void rcx_libjailbreak_translation_init(void);
