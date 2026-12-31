// vk_overlay_globals.c — 上屏用的全局量（duo_milestone 的 overlay 循环读它们）
#include <stdint.h>

int gQzOvN = 0;
float gQzOvRects[128] = {0};
double gQzOvSW = 0;
double gQzOvSH = 0;
volatile int gQzOvStop = 0;

void vk_ov_set_geom(double sw, double sh) { gQzOvSW = sw; gQzOvSH = sh; }

void vk_ov_set_box(int i, float x, float y, float w, float h) {
    if (i < 0 || i >= 32) return;
    gQzOvRects[i * 4 + 0] = x;
    gQzOvRects[i * 4 + 1] = y;
    gQzOvRects[i * 4 + 2] = w;
    gQzOvRects[i * 4 + 3] = h;
}

void vk_ov_set_count(int n) { gQzOvN = n; }
void vk_ov_stop(void) { gQzOvStop = 1; }
