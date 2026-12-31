// vk_esp.m — Van v3 S2：SpringBoard 里画 200x200 绿框（不读数据）
#import <Foundation/Foundation.h>
#include <string.h>
#include "remote_objc.h"

static uint64_t vk_esp_window = 0;

bool vk_esp_apply_in_session(void) {
    uint64_t scene = r_main_window_scene();
    uint64_t window = r_msg2(r_class("UIWindow"), "alloc", 0, 0, 0, 0);
    window = r_msg2(window, "initWithWindowScene:", scene, 0, 0, 0);
    if (!window) return false;
    double lvl = 1000000.0;
    r_msg2_main_raw(window, "setWindowLevel:", &lvl, sizeof(lvl), NULL, 0, NULL, 0, NULL, 0);
    r_msg2(window, "setUserInteractionEnabled:", 0, 0, 0, 0);
    r_msg2(window, "setHidden:", 0, 0, 0, 0);

    CGRect r = {{101.0, 337.0}, {200.0, 200.0}};   // 402x874 屏幕中央
    uint64_t v = r_msg2(r_class("UIView"), "alloc", 0, 0, 0, 0);
    v = r_msg2_main_raw(v, "initWithFrame:", &r, sizeof(r), NULL, 0, NULL, 0, NULL, 0);
    if (!v) return false;
    uint64_t lyr = r_msg2(v, "layer", 0, 0, 0, 0);
    double bw = 3.0;
    r_msg2_main_raw(lyr, "setBorderWidth:", &bw, sizeof(bw), NULL, 0, NULL, 0, NULL, 0);
    uint64_t cg = r_msg2(r_msg2(r_class("UIColor"), "greenColor", 0, 0, 0, 0), "CGColor", 0, 0, 0, 0);
    if (cg) r_msg2(lyr, "setBorderColor:", cg, 0, 0, 0);
    r_msg2(window, "addSubview:", v, 0, 0, 0);
    r_msg2(window, "makeKeyAndVisible", 0, 0, 0, 0);
    vk_esp_window = window;
    return true;
}

bool vk_esp_stop_in_session(void) {
    if (vk_esp_window) { r_msg2(vk_esp_window, "setHidden:", 1, 0, 0, 0); vk_esp_window = 0; }
    return true;
}
