//
//  vk_esp.m — Van v3 S2：SpringBoard 里画一个固定方块（不读数据）
//  以 remote_objc（r_class/r_msg2）远程调用在 SpringBoard 建 UIWindow + CAShapeLayer
//
#import <Foundation/Foundation.h>
#include "remote_objc.h"

static uint64_t vk_esp_window = 0;

// 把 200x200 绿框画到屏幕中央
bool vk_esp_apply_in_session(void) {
    @autoreleasepool {
        uint64_t app = r_msg2(r_class("UIApplication"), "sharedApplication", 0, 0, 0, 0);
        uint64_t wins = r_msg2(app, "windows", 0, 0, 0, 0);
        uint64_t host = r_msg2(wins, "firstObject", 0, 0, 0, 0);
        uint64_t scene = host ? r_msg2(host, "windowScene", 0, 0, 0, 0) : 0;
        uint64_t wcls = r_class("UIWindow");
        uint64_t window = r_msg2(wcls, "alloc", 0, 0, 0, 0);
        window = r_msg2(window, "initWithWindowScene:", scene, 0, 0, 0);
        if (!window) return false;
        r_msg2(window, "setUserInteractionEnabled:", 0, 0, 0, 0);
        r_msg2(window, "setHidden:", 0, 0, 0, 0);
        r_msg2(window, "makeKeyAndVisible", 0, 0, 0, 0);

        // CAShapeLayer 200x200 绿框（frame 用 setValue:forKey:@"frame" via NSValue）
        uint64_t layer = r_msg2(r_class("CAShapeLayer"), "layer", 0, 0, 0, 0);
        if (layer) {
            double sw = 402.0, sh = 874.0;
            uint64_t scr = r_msg2(r_class("UIScreen"), "mainScreen", 0, 0, 0, 0);
            uint64_t bounds = scr ? r_msg2(scr, "bounds", 0, 0, 0, 0) : 0;
            (void)bounds;
            double x = (sw - 200.0) / 2.0, y = (sh - 200.0) / 2.0;
            // CGRect 4 doubles → NSValue valueWithBytes:objCType:
            unsigned char buf[32];
            memcpy(buf, &x, 8); memcpy(buf + 8, &y, 8);
            double w = 200.0, h = 200.0;
            memcpy(buf + 16, &w, 8); memcpy(buf + 24, &h, 8);
            uint64_t nsval = r_msg2(r_class("NSValue"), "valueWithBytes:objCType:", (uint64_t)(uintptr_t)buf, 0, 0, 0);
            (void)nsval;
            r_msg2(layer, "setFrame:", 0, 0, 0, 0);   // TODO: CGRect via raw args (S2 先用整窗 view 代替)
        }
        vk_esp_window = window;
        return true;
    }
}

bool vk_esp_stop_in_session(void) {
    if (vk_esp_window) {
        r_msg2(vk_esp_window, "setHidden:", 1, 0, 0, 0);
        vk_esp_window = 0;
    }
    return true;
}
