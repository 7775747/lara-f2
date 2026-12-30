//
//  vk_autooffset.m
//  Van-内核 v1.0.3 —— 自动偏移（Terminus in-app offset generator / OffsetFinder2 移植的 kpf）
//
//  流程：hw.machine + kern.osversion + hw.target → libgrabkernel2 下载 exact-build kernelcache
//        → kpf_derive_file() 从 kernelcache 现算 kernel layout / host_stats / bulk / scratch /
//          trace ring / ANE geometry / process layout → 与现有 profile 对照并写入 gProfileExtra
//

#import <Foundation/Foundation.h>
#include <sys/sysctl.h>
#include <stdio.h>
#include <string.h>

#include "vk_autooffset.h"
#include "kpf.h"
#include "grabkernel.h"
#include "utils.h"
#include "offsets_profile.h"

static char gVkAutoSummary[1024] = "未运行";
static int gVkAutoState = 0;

const char *vk_autooffset_summary(void) { return gVkAutoSummary; }

static NSString *vkAo_sysctl(const char *name) {
    char b[128];
    size_t sz = sizeof(b);
    if (sysctlbyname(name, b, &sz, NULL, 0) != 0) return @"";
    b[sizeof(b) - 1] = 0;
    return [NSString stringWithUTF8String:b] ?: @"";
}

int vk_autooffset_run(void) {
    @autoreleasepool {
        NSString *machine = vkAo_sysctl("hw.machine");
        NSString *build = vkAo_sysctl("kern.osversion");
        NSString *board = vkAo_sysctl("hw.target");
        if (!machine.length || !build.length) {
            snprintf(gVkAutoSummary, sizeof(gVkAutoSummary), "自动偏移：sysctl 取 hw.machine / kern.osversion 失败");
            gVkAutoState = -1;
            return -1;
        }
        NSString *ident = [NSString stringWithFormat:@"%@-%@", machine.lowercaseString, build];
        NSArray<NSURL *> *caches = [[NSFileManager defaultManager]
            URLsForDirectory:NSCachesDirectory inDomains:NSUserDomainMask];
        NSURL *dir = [[caches firstObject] URLByAppendingPathComponent:@"Kernelcaches" isDirectory:YES];
        [[NSFileManager defaultManager] createDirectoryAtURL:dir withIntermediateDirectories:YES attributes:nil error:nil];
        NSURL *kc = [dir URLByAppendingPathComponent:
            [NSString stringWithFormat:@"kernelcache.%@.im4p", ident]];

        if (![[NSFileManager defaultManager] fileExistsAtPath:kc.path]) {
            if (!board.length) {
                snprintf(gVkAutoSummary, sizeof(gVkAutoSummary), "自动偏移：hw.target 不可用，无法下载 kernelcache");
                gVkAutoState = -2;
                return -2;
            }
            snprintf(gVkAutoSummary, sizeof(gVkAutoSummary), "自动偏移：下载 kernelcache（%@ / %@）…",
                     machine.UTF8String, build.UTF8String);
            NSString *os = [machine.lowercaseString hasPrefix:@"ipad"] ? @"iPadOS" : @"iOS";
            BOOL ok = grab_kernelcache_for(os, build, machine, board, kc.path);
            if (!ok) {
                NSString *e = grabkernel_last_error();
                snprintf(gVkAutoSummary, sizeof(gVkAutoSummary), "自动偏移：kernelcache 下载失败（%s）",
                         e.length ? e.UTF8String : "unknown");
                gVkAutoState = -2;
                return -2;
            }
        }

        KPFResult r;
        memset(&r, 0, sizeof(r));
        char err[256];
        err[0] = 0;
        // 缓存加速：同一 kernelcache（size+mtime 不变）直接用上次的 KPFResult（plist 缓存）
        NSDictionary *attrs = [[NSFileManager defaultManager] attributesOfItemAtPath:kc.path error:nil];
        NSString *stamp = [NSString stringWithFormat:@"%@|%llu|%.0f|%zu|v1", ident,
                           (unsigned long long)attrs.fileSize,
                           attrs.fileModificationDate.timeIntervalSince1970,
                           sizeof(KPFResult)];
        NSString *cacheKey = [@"vk.kpf.cache." stringByAppendingString:ident];
        NSDictionary *cached = [[NSUserDefaults standardUserDefaults] dictionaryForKey:cacheKey];
        BOOL cacheHit = NO;
        if ([cached[@"stamp"] isKindOfClass:NSString.class] &&
            [cached[@"stamp"] isEqualToString:stamp] &&
            [cached[@"result"] isKindOfClass:NSData.class] &&
            [(NSData *)cached[@"result"] length] == sizeof(KPFResult)) {
            memcpy(&r, ((NSData *)cached[@"result"]).bytes, sizeof(KPFResult));
            cacheHit = YES;
        }
        if (!cacheHit) {
            if (kpf_derive_file(kc.path.fileSystemRepresentation, &r, err, sizeof(err)) != 0) {
                snprintf(gVkAutoSummary, sizeof(gVkAutoSummary), "自动偏移：kpf_derive 失败（%s）",
                         err[0] ? err : "unknown");
                gVkAutoState = -3;
                return -3;
            }
            [[NSUserDefaults standardUserDefaults] setObject:
                @{@"stamp": stamp, @"result": [NSData dataWithBytes:&r length:sizeof(KPFResult)]}
                                                   forKey:cacheKey];
        }

        int match = 0, fill = 0, fix = 0;
        #define VK_AO_APPLY(field, value) do { \
            uint64_t v_ = (uint64_t)(value); \
            if (v_) { \
                if (gProfileExtra.field == 0) { gProfileExtra.field = v_; fill++; } \
                else if (gProfileExtra.field != v_) { fix++; gProfileExtra.field = v_; } \
                else { match++; } \
            } \
        } while (0)

        VK_AO_APPLY(static_kernel_base, r.staticKernelBase);
        VK_AO_APPLY(image_size, r.imageSize);
        VK_AO_APPLY(text_exec_base, r.textExecBase);
        VK_AO_APPLY(scratch_base, r.scratchBase);
        VK_AO_APPLY(scratch_size, r.scratchSize);
        VK_AO_APPLY(host_vm_info64_control_base, r.hostVMInfo64ControlBase);
        VK_AO_APPLY(host_vm_info64_data_base, r.hostVMInfo64DataBase);
        VK_AO_APPLY(bulk_read_control_base, r.bulkReadControlBase);
        VK_AO_APPLY(bulk_read_data_base, r.bulkReadDataBase);
        VK_AO_APPLY(bulk_read_ack_control_base, r.bulkReadAckControlBase);
        VK_AO_APPLY(bulk_read_ack_data_base, r.bulkReadAckDataBase);
        VK_AO_APPLY(bulk_control_base, r.bulkReadControlBase);
        VK_AO_APPLY(bulk_data_base, r.bulkReadDataBase);
        VK_AO_APPLY(bulk_ack_control_base, r.bulkReadAckControlBase);
        VK_AO_APPLY(bulk_ack_data_base, r.bulkReadAckDataBase);
        VK_AO_APPLY(bulk_flavor, r.bulkReadFlavor);
        VK_AO_APPLY(bulk_count, r.bulkReadCount);
        VK_AO_APPLY(bulk_ack_flavor, r.bulkReadAckFlavor);
        VK_AO_APPLY(bulk_ack_count, r.bulkReadAckCount);
        VK_AO_APPLY(trace_ring_base, r.traceRingBase);
        VK_AO_APPLY(trace_ring_counter, r.traceRingCounter);
        VK_AO_APPLY(allproc, r.allproc);
        #undef VK_AO_APPLY

        snprintf(gVkAutoSummary, sizeof(gVkAutoSummary),
                 "自动偏移 ✅ kpf%s：uuid=%.36s static=0x%llx image=0x%llx text_exec=0x%llx scratch=0x%llx+0x%llx "
                 "hostvm=0x%llx/0x%llx bulk=0x%llx/0x%llx ane_subtype=%u 对照 match=%d fill=%d fix=%d",
                 cacheHit ? "（缓存）" : "",
                 r.kernelUUID,
                 (unsigned long long)r.staticKernelBase,
                 (unsigned long long)r.imageSize,
                 (unsigned long long)r.textExecBase,
                 (unsigned long long)r.scratchBase,
                 (unsigned long long)r.scratchSize,
                 (unsigned long long)r.hostVMInfo64ControlBase,
                 (unsigned long long)r.hostVMInfo64DataBase,
                 (unsigned long long)r.bulkReadControlBase,
                 (unsigned long long)r.bulkReadDataBase,
                 (unsigned)r.writeRegister, match, fill, fix);
        gVkAutoState = 1;
        return 0;
    }
}
