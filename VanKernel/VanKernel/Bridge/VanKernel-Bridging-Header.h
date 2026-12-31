//
//  VanKernel-Bridging-Header.h
//  Van-内核 v1.0.0
//

#import <Foundation/Foundation.h>
#import "vk_bridge.h"
#import "vk_autooffset.h"

// v1.1 上屏（RemoteCall）
int qz_term_overlay_run(void);
int qz_target_layout_check(void);

// v1.1 上屏：overlay 全局量 setter（duo_milestone overlay 读 gQzOvRects/gQzOvN）
void vk_ov_set_geom(double sw, double sh);
void vk_ov_set_box(int i, float x, float y, float w, float h);
void vk_ov_set_count(int n);
void vk_ov_stop(void);
