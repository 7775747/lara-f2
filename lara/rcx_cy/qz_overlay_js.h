//
//  qz_overlay_js.h
//  轻舟悬浮绘制（QuickLoader JS 通道）入口
//

#ifndef qz_overlay_js_h
#define qz_overlay_js_h

#import <stdbool.h>
#import <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

// portraitW/portraitH: 竖屏下的屏幕宽高（点）；scale: UIScreen.mainScreen.scale。
bool qz_overlay_start_with_size(double portraitW, double portraitH, double scale);
void qz_overlay_stop(void);
bool qz_overlay_is_active(void);

// JS setup 建好 UIWindow 之后回调，停用时用来隐藏。
void qz_overlay_note_window(uint64_t win);
// 0=自动（读 SpringBoard scene/状态栏方向）1=不旋转 2=竖屏窗口+接口方向4映射 3=竖屏窗口+接口方向3映射
void qz_overlay_set_rotmode(int mode);

#ifdef __cplusplus
}
#endif

#endif /* qz_overlay_js_h */
