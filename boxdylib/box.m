// box.m — 在 SpringBoard 里常驻的画框 dylib（Van 注入器项目）
// 框坐标由 App 写进共享文件（mmap），这里每帧读出来 → 设 frame
#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#include <sys/mman.h>
#include <fcntl.h>
#include <unistd.h>
#include <string.h>

#define BOX_MAX 32
#define SHM_PATH "/var/mobile/Library/Caches/van_box.dat"

typedef struct {
    int32_t n;                 // 生效框数
    int32_t stop;              // 置 1 → 停止
    float rect[BOX_MAX * 4];   // x,y,w,h（屏幕像素）
} van_box_shm_t;

static van_box_shm_t *gShm;
static UIWindow *gWin;
static NSMutableArray<UIView *> *gBoxes;

static void van_box_tick(void) {
    if (!gShm || !gBoxes) return;
    int n = gShm->n; if (n < 0) n = 0; if (n > BOX_MAX) n = BOX_MAX;
    for (int i = 0; i < BOX_MAX; i++) {
        UIView *v = gBoxes[i];
        if (i >= n) { if (!v.hidden) v.hidden = YES; continue; }
        CGRect r = CGRectMake(gShm->rect[i*4], gShm->rect[i*4+1],
                              gShm->rect[i*4+2], gShm->rect[i*4+3]);
        if (CGRectEqualToRect(v.frame, r) == NO) v.frame = r;
        if (v.hidden) v.hidden = NO;
    }
}

__attribute__((constructor)) static void van_box_init(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        int fd = open(SHM_PATH, O_RDONLY);
        if (fd >= 0) {
            void *p = mmap(NULL, sizeof(van_box_shm_t), PROT_READ, MAP_SHARED, fd, 0);
            if (p != MAP_FAILED) gShm = (van_box_shm_t *)p;
        }
        UIWindowScene *scene = nil;
        for (UIScene *s in UIApplication.sharedApplication.connectedScenes) {
            if ([s isKindOfClass:[UIWindowScene class]]) { scene = (UIWindowScene *)s; break; }
        }
        if (!scene) return;
        gWin = [[UIWindow alloc] initWithWindowScene:scene];
        gWin.frame = scene.coordinateSpace.bounds;
        gWin.windowLevel = 1000000;
        gWin.backgroundColor = UIColor.clearColor;
        gWin.userInteractionEnabled = NO;
        gBoxes = [NSMutableArray arrayWithCapacity:BOX_MAX];
        for (int i = 0; i < BOX_MAX; i++) {
            UIView *v = [[UIView alloc] init];
            v.backgroundColor = UIColor.whiteColor;
            v.hidden = YES;
            [gWin addSubview:v];
            [gBoxes addObject:v];
        }
        gWin.hidden = NO;
        [NSTimer scheduledTimerWithTimeInterval:0.033 repeats:YES block:^(NSTimer *t) {
            van_box_tick();
        }];
        NSLog(@"[vanbox] loaded shm=%p win=%p", gShm, gWin);
    });
}
