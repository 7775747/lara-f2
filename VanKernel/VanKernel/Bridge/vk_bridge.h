//
//  vk_bridge.h
//  Van-内核 v1.0.0 —— Terminus 内核模块的最小桥接层（只有 kread/kwrite + 4 项自检）
//

#ifndef vk_bridge_h
#define vk_bridge_h

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/// 当前进度/状态文字（krw_init 的 progress 回调写入）
const char *vk_status_text(void);

/// 读 machine+build，加载并校验 lara 签名 offsets profile（先缓存，再 bundle 内置 qz_profiles）
/// 返回 0 成功；负数失败
int vk_profile_prepare(void);

/// Terminus ANE → krw_init（含重试）；返回 0 成功
int vk_kernel_start(void);

/// 内核是否就绪
int vk_kernel_ready(void);

/// 安全退出：释放内核会话（krw_fini：ANE transport / socket 载体 / 页锁）
int vk_kernel_stop(void);

uint64_t vk_kernel_base(void);
uint64_t vk_kernel_slide(void);
uint64_t vk_static_kernel_base(void);
uint64_t vk_scratch_cell(void);
int vk_carrier_active(void);

/// kread/kwrite（4 项自检用）
uint64_t vk_kread64(uint64_t addr);
int vk_kwrite64(uint64_t addr, uint64_t val);
int vk_kread64_checked(uint64_t addr, uint64_t *out);

/// 双读一致重试（L1ght kutils_read64_checked 做法）：同一地址连续两次值相同才接受，最多 8 次
int vk_kread64_consistent(uint64_t addr, uint64_t *out);
/// 最近一次 kread/kwrite 的真实返回码 + 步骤（不吞成 -4）
int vk_last_rc(void);
const char *vk_last_step(void);

/// ---- 读取层（v1.0.4）：allproc → ShadowTrackerExtra → pmap → 读游戏内存 ----
int vk_game_proc_find(void);          // 返回 pid；<0 未找到
uint64_t vk_game_pmap(void);          // 游戏进程 pmap（缓存）
int vk_game_read(uint64_t va, void *buf, size_t len);   // 0 成功
uint64_t vk_game_read64(uint64_t va);
uint64_t vk_game_base(void);          // 游戏主程序 image base（扫描 pmap/mach-o）
void vk_game_reset(void);

/// v1.1.4: 把 stdout/stderr（[ov]/[vk][step]/libkrw 行）抓到文件，供复制日志读
void vk_log_capture_init(const char *path);
int vk_log_capture_tail(char *buf, int cap);

/// gzip 解压（offsets_db 的 *.json.gz）；返回 0 成功，outLen 为解压长度
int vk_gunzip(const void *src, size_t srclen, void *dst, size_t dstcap, size_t *outLen);

/// 按名字设置/读取内核偏移全局量（"off_thread_t_tro" 等）；1=命中
int vk_offset_set(const char *name, uint64_t value, uint32_t *outOld);
uint32_t vk_offset_get(const char *name);

#ifdef __cplusplus
}
#endif

#endif /* vk_bridge_h */
