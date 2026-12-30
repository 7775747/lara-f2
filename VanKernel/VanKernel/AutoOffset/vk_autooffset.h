//
//  vk_autooffset.h
//  Van-内核 v1.0.3 —— 自动偏移：Terminus kpf（OffsetFinder2 移植）从本机 kernelcache 现算
//

#ifndef vk_autooffset_h
#define vk_autooffset_h

#ifdef __cplusplus
extern "C" {
#endif

/// 最近一次自动偏移结果（中文一行摘要）
const char *vk_autooffset_summary(void);

/// 下载/读取本机 kernelcache → kpf_derive → 对照并写入 gProfileExtra。
/// 返回 0 成功；负数失败（-1 sysctl / -2 下载失败 / -3 推导失败）
int vk_autooffset_run(void);

#ifdef __cplusplus
}
#endif

#endif /* vk_autooffset_h */
