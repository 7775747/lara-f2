// VkEsp_Tweak.x — jinsb native tweak（Van和平精英）S4
// 读链：多方案找游戏 pid（sysctl / libproc / LS / 内核 allproc+校验）→ 多方案 attach（3 组偏移 + pmap 页表根校验 + 共享缓存 probe）
//       → 多方案 base（map 正向/反向遍历 + Mach-O 可执行头校验，多个候选可轮换）→ 页表走查 + physical aperture 读用户内存。
// 画：主题色 / 框形状（方框 四角 圆角）/ 框材质（实线 霓虹 玻璃 双线）/ 描边 / 细调（线宽 透明度 字号）/
//     血量样式（百分比 圆环 分段）/ 血量颜色 / 血量自定义 / 扫描帧率，全部走 VkEsp prefs。屏幕尺寸自适应（UIScreen / scene / UIWindow）。
@import UIKit;
#import "RLTweak.h"
#import "Kernel.h"
#include <pthread.h>
#include <unistd.h>
#include <string.h>
#include <math.h>
#include <sys/sysctl.h>
#include <sys/time.h>
#include <ctype.h>
#include <errno.h>
#include <dlfcn.h>

extern void van_preview_set(NSString *json);

typedef struct {
    float x, y, w, h;
    float hp;          // 0..1，<0 未知
    float dist;
    int enemy;
    char name[24];
} VkItem;

static UIWindow *gWin;
static CAShapeLayer *gGlow, *gHalo, *gFill, *gBoxE, *gBoxN;
static CAShapeLayer *gSegBg, *gSegFg, *gRingBg, *gRingFg, *gLineHalo, *gLineL, *gAlertL;
static NSMutableArray<UILabel *> *gLabels;
static volatile int gRun;
static int gStarted;
static pthread_t gThread;
static uint64_t gBase, gGnames, gLocalPawn;
static int32_t gLocalTeam = -1;
static volatile int32_t gGamePid = -1;
static volatile int gAttached;
static int gWorldBad;
static int gReadErr;
static int gDrawNo, gDrawBusy;
static volatile double gScreenW, gScreenH;
static int gScreenWarned;
static VkItem gItems[64];
static volatile int gItemCount;
static int gTick, gCharN;
static int gFps, gFpsCount;
static double gFpsT0;

// ---------------- prefs ----------------
static BOOL gBox=YES, gName=YES, gHp=YES, gDist=YES, gLine=YES, gAlert=NO, gTeam=YES, gStroke=YES;
static double gBoxW=2.0, gLineW=1.5, gHpW=3.0, gMaxDist=200.0, gAlertDist=30.0, gOpacity=1.0, gHpOpacity=1.0, gFontSize=13.0;
static int gShape=0, gTheme=0, gFrame=0, gHpStyle=0, gHpColor=1, gScanFps=30;
static double gLastReconnect, gLastSelftest;
static UIColor *gThemeCache[4], *gHpCache[5], *gTeamColor;

static inline double vkesp_now(void) { struct timeval tv; gettimeofday(&tv, NULL); return (double)tv.tv_sec + (double)tv.tv_usec / 1e6; }
static inline int uptr(uint64_t v) { return v > 0x100000000ULL && (v >> 40) == 0; }
static inline uint64_t gk64(uint64_t a){ uint64_t v=0; if (fc_game_kread(a,&v,8)) { gReadErr++; return 0; } return v; }
static inline uint32_t gk32(uint64_t a){ uint32_t v=0; if (fc_game_kread(a,&v,4)) { gReadErr++; return 0; } return v; }
static inline float    gkf (uint64_t a){ float f=0; if (fc_game_kread(a,&f,4)) { gReadErr++; return 0; } return f; }
static NSString *gfname(uint64_t idx){
    if(!idx||!gGnames) return @"";
    uint64_t tbl = gk64(gGnames + (idx/0x4000)*8); if(!uptr(tbl)) return @"";
    uint64_t e = gk64(tbl + (idx%0x4000)*8); if(!uptr(e)) return @"";
    char b[33]={0}; if (fc_game_kread(e+0x10,b,32)) { gReadErr++; return @""; }
    return [NSString stringWithUTF8String:b] ?: @"";
}
static int isChar(NSString *n){
    NSString *l = n.lowercaseString;
    return ([l containsString:@"stextra"] && [l containsString:@"char"]) || [l containsString:@"simplechar"] || [l containsString:@"trainplayerpawn"] || [l containsString:@"chara"];
}

static UIColor *vkesp_theme(int i) {
    if (i < 0 || i > 3) i = 0;
    if (!gThemeCache[i]) {
        switch (i) {
            case 1: gThemeCache[i] = [UIColor colorWithRed:0.35 green:0.86 blue:1.0 alpha:1.0]; break;   // 冰蓝
            case 2: gThemeCache[i] = [UIColor colorWithRed:0.70 green:0.45 blue:1.0 alpha:1.0]; break;   // 电紫
            case 3: gThemeCache[i] = [UIColor colorWithRed:1.0 green:0.72 blue:0.15 alpha:1.0]; break;   // 琥珀
            default: gThemeCache[i] = [UIColor colorWithRed:0.0 green:1.0 blue:0.5 alpha:1.0]; break;   // 荧光绿
        }
    }
    return gThemeCache[i];
}
static UIColor *vkesp_hpcolor(int i) {
    if (i < 0 || i > 4) i = 1;
    if (!gHpCache[i]) {
        switch (i) {
            case 0: gHpCache[i] = [UIColor colorWithRed:1.0 green:0.27 blue:0.27 alpha:1.0]; break;      // 红
            case 2: gHpCache[i] = [UIColor colorWithRed:1.0 green:0.83 blue:0.15 alpha:1.0]; break;      // 黄
            case 3: gHpCache[i] = [UIColor colorWithRed:0.30 green:0.65 blue:1.0 alpha:1.0]; break;      // 蓝
            case 4: gHpCache[i] = [UIColor colorWithRed:0.95 green:0.96 blue:1.0 alpha:1.0]; break;      // 白
            default: gHpCache[i] = [UIColor colorWithRed:0.20 green:0.95 blue:0.45 alpha:1.0]; break;   // 绿
        }
    }
    return gHpCache[i];
}

static void vkesp_read_prefs(void) {
    gBox   = rl_pref_bool("VkEsp", "box");
    gName  = rl_pref_bool("VkEsp", "name");
    gHp    = rl_pref_bool("VkEsp", "hp");
    gDist  = rl_pref_bool("VkEsp", "dist");
    gLine  = rl_pref_bool("VkEsp", "line");
    gAlert = rl_pref_bool("VkEsp", "alert");
    gTeam  = rl_pref_bool("VkEsp", "team");
    gStroke = rl_pref_bool("VkEsp", "stroke");
    int s;
    s = rl_pref_choice("VkEsp", "shape"); gShape = (s < 0 || s > 2) ? 0 : s;
    s = rl_pref_choice("VkEsp", "theme"); gTheme = (s < 0 || s > 3) ? 0 : s;
    s = rl_pref_choice("VkEsp", "frame"); gFrame = (s < 0 || s > 3) ? 0 : s;
    s = rl_pref_choice("VkEsp", "hpStyle"); gHpStyle = (s < 0 || s > 2) ? 0 : s;
    s = rl_pref_choice("VkEsp", "hpColor"); gHpColor = (s < 0 || s > 4) ? 1 : s;
    s = rl_pref_choice("VkEsp", "scanFps"); gScanFps = (s == 1) ? 60 : (s == 2) ? 120 : 30;
    gBoxW = rl_pref_double("VkEsp", "boxWidth"); if (gBoxW < 0.5) gBoxW = 2.0; if (gBoxW > 6.0) gBoxW = 6.0;
    gLineW = rl_pref_double("VkEsp", "lineWidth"); if (gLineW < 0.5) gLineW = 1.5; if (gLineW > 6.0) gLineW = 6.0;
    gHpW = rl_pref_double("VkEsp", "hpWidth"); if (gHpW < 1.0) gHpW = 3.0; if (gHpW > 8.0) gHpW = 8.0;
    gOpacity = rl_pref_double("VkEsp", "opacity"); if (gOpacity < 5.0) gOpacity = 100.0; gOpacity = fmin(100.0, gOpacity) / 100.0;
    gHpOpacity = rl_pref_double("VkEsp", "hpOpacity"); if (gHpOpacity < 5.0) gHpOpacity = 100.0; gHpOpacity = fmin(100.0, gHpOpacity) / 100.0;
    gFontSize = rl_pref_double("VkEsp", "fontSize"); if (gFontSize < 6.0) gFontSize = 13.0; if (gFontSize > 24.0) gFontSize = 24.0;
    gMaxDist = rl_pref_double("VkEsp", "maxDist"); if (gMaxDist < 10.0) gMaxDist = 200.0;
    gAlertDist = rl_pref_double("VkEsp", "alertDist"); if (gAlertDist < 2.0) gAlertDist = 30.0;
    double sa = rl_pref_double("VkEsp", "selftestAt");
    if (sa > 0 && sa != gLastSelftest) { gLastSelftest = sa; fc_van_selftest_in_session(); }
    double ra = rl_pref_double("VkEsp", "reconnectAt");
    if (ra > 0 && ra != gLastReconnect) {
        gLastReconnect = ra;
        if (gAttached || gGamePid > 0 || gBase) {
            rl_log(@"[ov] reconnect requested");
            gGamePid = -1; gAttached = 0; gBase = 0; gGnames = 0; gWorldBad = 0; gLocalTeam = -1; gLocalPawn = 0;
        }
    }
}

// ---------------- 多方案找 pid ----------------
// 0: SBApplicationController（jinsb AppInject.m 同款：sharedInstance → applicationWithBundleIdentifier: → processState → pid）
//    + LSApplicationWorkspace allInstalledApplications 兜底（jinsb app_list 同款写法）
// 1: 内核 allproc 列 pid（fc_pid_list）→ libproc proc_pidpath / sysctl(KERN_PROC_PID) comm 比对
// 2: libproc proc_listallpids + proc_pidpath
// 3: sysctl KERN_PROC_ALL（本沙盒 EPERM，被拒后本次运行不再试）
enum { PM_SB = 0, PM_ALLPROC, PM_LIBPROC, PM_SYSCTL, PM_COUNT };
static int gPidScore[PM_COUNT];
static int gPidMethod = -1;
static int gSysctlDead;
static const char *vkesp_pm_name(int m) {
    switch (m) { case PM_SB: return "SBApplicationController"; case PM_ALLPROC: return "allproc"; case PM_LIBPROC: return "libproc"; case PM_SYSCTL: return "sysctl"; }
    return "?";
}

static int vkesp_name_match(const char *s) {
    if (!s || !*s) return 0;
    char b[512]; size_t n = 0; for (; s[n] && n < sizeof(b) - 1; n++) b[n] = (char)tolower((unsigned char)s[n]); b[n] = 0;
    return strstr(b, "shadowtracker") || strstr(b, "shadowtrack") || strstr(b, "pubgm") || strstr(b, "tmgp") ||
           strstr(b, "gameforpeace") || strstr(b, "heping") || strstr(b, "peace");
}

static int (*vkesp_pidpath_fn(void))(int, void *, uint32_t) {
    static int (*fn)(int, void *, uint32_t); static int looked;
    if (!looked) { looked = 1; fn = (int (*)(int, void *, uint32_t))dlsym(RTLD_DEFAULT, "proc_pidpath");
        if (!fn) { void *h = dlopen("/usr/lib/libproc.dylib", RTLD_LAZY); if (!h) h = dlopen("/usr/lib/system/libproc.dylib", RTLD_LAZY); if (h) fn = (int (*)(int, void *, uint32_t))dlsym(h, "proc_pidpath"); } }
    return fn;
}
static int (*vkesp_listpids_fn(void))(void *, int) {
    static int (*fn)(void *, int); static int looked;
    if (!looked) { looked = 1; fn = (int (*)(void *, int))dlsym(RTLD_DEFAULT, "proc_listallpids");
        if (!fn) { void *h = dlopen("/usr/lib/libproc.dylib", RTLD_LAZY); if (!h) h = dlopen("/usr/lib/system/libproc.dylib", RTLD_LAZY); if (h) fn = (int (*)(void *, int))dlsym(h, "proc_listallpids"); } }
    return fn;
}
static int vkesp_comm_of_pid(int32_t pid, char *out, size_t cap) {
    if (gSysctlDead) return 0;
    int mib[4] = { CTL_KERN, KERN_PROC, KERN_PROC_PID, pid };
    struct kinfo_proc kp; size_t len = sizeof(kp); memset(&kp, 0, sizeof(kp));
    errno = 0;
    if (sysctl(mib, 4, &kp, &len, NULL, 0) != 0) { if (errno == EPERM || errno == EACCES) { gSysctlDead = 1; rl_log(@"[ov] sysctl 被沙盒拒绝 (errno=%d)，本次运行不再尝试", errno); } return 0; }
    if (len < sizeof(kp)) return 0;
    const char *c = kp.kp_proc.p_comm; if (!c || !c[0]) return 0;
    strlcpy(out, c, cap); return out[0] != 0;
}

static NSArray<NSString *> *vkesp_bundles(void) {
    return @[@"com.tencent.tmgp.pubgmhd", @"com.tencent.tmgp.pubgm", @"com.tencent.gameforpeace", @"com.tencent.ig", @"com.rekoo.pubgm", @"com.tencent.tmgp.pubgm.hd"];
}
@interface NSObject (VanSB)
+ (id)sharedInstance;
+ (id)defaultWorkspace;
- (NSArray *)allInstalledApplications;
- (NSString *)applicationIdentifier;
- (id)applicationWithBundleIdentifier:(NSString *)bundle;
- (id)processState;
- (int)pid;
@end
static int32_t vkesp_pid_sb(void) {
    NSArray<NSString *> *bundles = vkesp_bundles();
    @try {
        id ctrl = [(id)rl_getClass("SBApplicationController") sharedInstance];
        if (ctrl) {
            for (NSString *b in bundles) {
                @try {
                    id app = [ctrl applicationWithBundleIdentifier:b];
                    if (!app) continue;
                    id st = [app processState];
                    int p = st ? [st pid] : 0;
                    if (p > 0) return p;
                } @catch (id e) { }
            }
        }
    } @catch (id e) { rl_log(@"[ov] SBApplicationController: %@", e); }
    @try {
        id ws = [(id)rl_getClass("LSApplicationWorkspace") defaultWorkspace];
        if (ws) {
            NSArray *apps = [ws allInstalledApplications];
            for (id p in apps) {
                @try {
                    NSString *ident = [p applicationIdentifier];
                    if (!ident || ![bundles containsObject:ident]) continue;
                    id st = [p processState];
                    int pp = st ? [st pid] : 0;
                    if (pp > 0) return pp;
                } @catch (id e) { }
            }
        }
    } @catch (id e) { rl_log(@"[ov] LSApplicationWorkspace allInstalledApplications: %@", e); }
    return -1;
}
// 内核 allproc 列 pid → 用户态看名字
static int32_t vkesp_pid_allproc(void) {
    int32_t pids[1024];
    int n = fc_pid_list(pids, 1024);
    if (n <= 0) return -1;
    int (*pidpath)(int, void *, uint32_t) = vkesp_pidpath_fn();
    if (!pidpath && gSysctlDead) return -1;
    for (int i = 0; i < n; i++) {
        char path[512] = {0};
        if (pidpath && pidpath(pids[i], path, (uint32_t)sizeof(path)) > 0) { if (vkesp_name_match(path)) return pids[i]; }
        char comm[32] = {0};
        if (vkesp_comm_of_pid(pids[i], comm, sizeof(comm)) && vkesp_name_match(comm)) return pids[i];
    }
    return -1;
}
// libproc proc_listallpids + proc_pidpath
static int32_t vkesp_pid_libproc(void) {
    int (*listpids)(void *, int) = vkesp_listpids_fn();
    int (*pidpath)(int, void *, uint32_t) = vkesp_pidpath_fn();
    if (!listpids) return -1;
    int cap = 4096;
    int *pids = (int *)malloc(sizeof(int) * (size_t)cap);
    if (!pids) return -1;
    int n = listpids(pids, (int)(sizeof(int) * (size_t)cap));
    int32_t found = -1;
    if (n > 0) {
        int cnt = n > cap ? n / (int)sizeof(int) : n;
        if (cnt > cap) cnt = cap;
        for (int i = 0; i < cnt; i++) {
            char path[512] = {0};
            if (pidpath && pidpath(pids[i], path, (uint32_t)sizeof(path)) > 0) { if (vkesp_name_match(path)) { found = pids[i]; break; } continue; }
            char comm[32] = {0};
            if (vkesp_comm_of_pid(pids[i], comm, sizeof(comm)) && vkesp_name_match(comm)) { found = pids[i]; break; }
        }
    }
    free(pids);
    return found;
}
// sysctl KERN_PROC_ALL（被沙盒拒绝就永久跳过）
static int32_t vkesp_pid_sysctl(void) {
    if (gSysctlDead) return -1;
    int mib[4] = { CTL_KERN, KERN_PROC, KERN_PROC_ALL, 0 };
    size_t len = 0; errno = 0;
    if (sysctl(mib, 4, NULL, &len, NULL, 0) != 0 || !len) {
        if (errno == EPERM || errno == EACCES) { gSysctlDead = 1; rl_log(@"[ov] sysctl KERN_PROC_ALL 被拒 (errno=%d)，本次运行不再尝试", errno); }
        return -1;
    }
    struct kinfo_proc *kp = (struct kinfo_proc *)malloc(len);
    if (!kp) return -1;
    int32_t found = -1;
    if (sysctl(mib, 4, kp, &len, NULL, 0) == 0) {
        int n = (int)(len / sizeof(*kp));
        for (int i = 0; i < n; i++) if (vkesp_name_match(kp[i].kp_proc.p_comm)) { found = kp[i].kp_proc.p_pid; break; }
    }
    free(kp);
    return found;
}

static int32_t vkesp_find_game_pid(void) {
    int order[PM_COUNT] = { PM_SB, PM_ALLPROC, PM_LIBPROC, PM_SYSCTL };
    for (int i = 1; i < PM_COUNT; i++) { int x = order[i], j = i - 1; while (j >= 0 && gPidScore[order[j]] < gPidScore[x]) { order[j + 1] = order[j]; j--; } order[j + 1] = x; }
    int32_t fallback = -1; int fallbackMethod = -1;
    for (int k = 0; k < PM_COUNT; k++) {
        int m = order[k]; int32_t pid = -1;
        switch (m) {
            case PM_SB: pid = vkesp_pid_sb(); break;
            case PM_ALLPROC: pid = vkesp_pid_allproc(); break;
            case PM_LIBPROC: pid = vkesp_pid_libproc(); break;
            case PM_SYSCTL: pid = vkesp_pid_sysctl(); break;
        }
        if (pid <= 0) continue;
        if (fc_proc_by_pid(pid)) {
            gPidMethod = m; gPidScore[m] += 1;
            rl_log(@"[ov] game pid=%d via %s (score %d)", pid, vkesp_pm_name(m), gPidScore[m]);
            return pid;
        }
        if (fallback < 0) { fallback = pid; fallbackMethod = m; }
        rl_log(@"[ov] pid %d (%s) not in allproc yet, keep as fallback", pid, vkesp_pm_name(m));
    }
    if (fallback > 0) { gPidMethod = fallbackMethod; gPidScore[fallbackMethod] += 1; rl_log(@"[ov] game pid=%d via %s (unverified)", fallback, vkesp_pm_name(fallbackMethod)); return fallback; }
    rl_log(@"[ov] game pid not found (SB/allproc/libproc/sysctl all failed)");
    return -1;
}

// ---------------- 读 ----------------
static void vkesp_update_screen(BOOL force);

static void vkesp_read(void) {
    vkesp_read_prefs();
    if (gScreenW < 1.0 || gScreenH < 1.0) {
        if (!gScreenWarned) { gScreenWarned = 1; dispatch_async(rl_tweak_queue(), ^{ vkesp_update_screen(YES); }); }
        gTick++; return;
    }
    if (!gAttached) {
        if (gGamePid < 0 && (gTick % 15) == 0) { gGamePid = vkesp_find_game_pid(); if (gGamePid > 0) rl_log(@"[ov] game pid=%d via %s", gGamePid, gPidMethod >= 0 ? vkesp_pm_name(gPidMethod) : "?"); }
        if (gGamePid > 0) {
            int rc = fc_game_attach(gGamePid);
            if (rc == 0) { gAttached = 1; gBase = 0; gWorldBad = 0; gGnames = 0; gLocalTeam = -1; gLocalPawn = 0; rl_log(@"[ov] game attached pid=%d variant=%d", gGamePid, fc_game_attach_variant()); }
            else if ((gTick % 15) == 0) rl_log(@"[ov] attach(%d) rc=%d", gGamePid, rc);
        }
        if (!gAttached) { gTick++; return; }
    }
    if (!gBase) {
        gBase = fc_game_base();
        if (gBase) rl_log(@"[ov] game base=0x%llx (%d candidates)", gBase, fc_game_base_count());
        else { if ((gTick % 15) == 0) rl_log(@"[ov] game base not found"); gTick++; return; }
    }
    gReadErr = 0;
    gItemCount = 0; gCharN = 0;
    if (!gGnames) gGnames = gk64(gBase + 0x12886D28);
    uint64_t world = gk64(gBase + 0x11CEA348);
    if (!uptr(world)) {
        gWorldBad++;
        if (gWorldBad >= 12) {
            gWorldBad = 0;
            uint64_t nb = fc_game_base_next();
            if (nb && nb != gBase) { gBase = nb; rl_log(@"[ov] world bad -> next base 0x%llx", gBase); }
            else { rl_log(@"[ov] world bad -> re-attach"); gAttached = 0; gBase = 0; gGamePid = -1; gGnames = 0; gLocalTeam = -1; gLocalPawn = 0; }
        }
        if ((gTick % 15) == 0) rl_log(@"[ov] GWorld=0 (base=0x%llx err=%d bad=%d)", gBase, gReadErr, gWorldBad);
        gTick++; return;
    }
    gWorldBad = 0;
    uint64_t lvl = gk64(world+0x30); if(!uptr(lvl)) lvl = gk64(world+0xB8);
    if(!uptr(lvl)){ uint64_t la=gk64(world+0xA8); if(uptr(la)){ lvl=gk64(la); } }
    if(!uptr(lvl)) { if ((gTick % 20) == 0) rl_log(@"[ov] level 0"); gTick++; return; }
    uint64_t arr = gk64(lvl+0xA0); uint32_t num = gk32(lvl+0xA8);
    if(!uptr(arr)||num==0||num>4096){ if ((gTick % 20) == 0) rl_log(@"[ov] actors bad %u", num); gTick++; return; }
    // 相机
    uint64_t cam=0;
    for(uint32_t i=0;i<num && i<256;i++){
        uint64_t a = gk64(arr + i*8); if(!uptr(a)) continue;
        uint32_t fi = gk32(a + 0x18);
        NSString *nm = gfname(fi);
        if([nm.lowercaseString containsString:@"playercameramanager"]){ cam=a; break; }
    }
    if(!cam){ if ((gTick % 20) == 0) rl_log(@"[ov] cam not found"); gTick++; return; }
    float cx=gkf(cam+0x650), cy=gkf(cam+0x650+4), cz=gkf(cam+0x650+8);
    float pitch=gkf(cam+0x668), yaw=gkf(cam+0x66c), roll=gkf(cam+0x670); float fov=gkf(cam+0x680);
    if(!(fov>20&&fov<150)) { gTick++; return; }
    // 自己（PlayerController → Pawn → Team），用来分队色；读不到就全当敌人
    if (gLocalTeam < 0 && (gTick % 40) == 0) {
        uint64_t pc = 0;
        for (uint64_t o = 0; o < 0x800; o += 8) {
            uint64_t v = gk64(world + o); if (!uptr(v)) continue;
            NSString *n = gfname(gk32(v + 0x18)).lowercaseString;
            if ([n containsString:@"playercontroller"]) { pc = v; break; }
        }
        if (pc) {
            uint64_t pw = gk64(pc + 0x5D8); if (!uptr(pw)) pw = gk64(pc + 0x5E8);
            if (uptr(pw)) {
                gLocalPawn = pw;
                gLocalTeam = (int32_t)gk32(pw + 0xB78);
            }
            rl_log(@"[ov] local pc=0x%llx pawn=0x%llx team=%d", pc, pw, gLocalTeam);
        }
    }
    double sw=gScreenW, sh=gScreenH;
    double D2R=M_PI/180.0, sp=sinf(pitch*D2R), cp=cosf(pitch*D2R), syw=sinf(yaw*D2R), cyw=cosf(yaw*D2R), sr=sinf(roll*D2R), cr=cosf(roll*D2R);
    double m00=cp*cyw, m01=cp*syw, m02=sp, m10=sr*sp*cyw-cr*syw, m11=sr*sp*syw+cr*cyw, m12=-sr*cp,
           m20=-(cr*sp*cyw+sr*syw), m21=cyw*sr-cr*sp*syw, m22=cr*cp, tanH=tanf(fov*D2R*0.5), aspect=sw/(sh>0?sh:1.0);
    int nb = 0;
    for(uint32_t i=0;i<num && i<256;i++){
        uint64_t a=gk64(arr+i*8); if(!uptr(a)) continue;
        if (a == gLocalPawn) continue;
        NSString *nm=gfname(gk32(a+0x18)); if(!nm.length||!isChar(nm)) continue;
        float x=gkf(a+0x180), y=gkf(a+0x180+4), z=gkf(a+0x180+8);
        if (!isfinite(x) || !isfinite(y) || !isfinite(z)) continue;
        double dx=x-cx, dy=y-cy, dz=z-cz;
        double d = sqrt(dx*dx + dy*dy + dz*dz);
        if (d > gMaxDist) continue;
        double xf=dx*m00+dy*m01+dz*m02, yf=dx*m10+dy*m11+dz*m12, zf=dx*m20+dy*m21+dz*m22;
        if(xf<=1.0) continue;
        double ndcx=(yf/xf)/tanH, ndcy=(zf/xf)/(tanH/aspect);
        if(!(ndcx>-1&&ndcx<1&&ndcy>-1&&ndcy<1)) continue;
        double sx=(ndcx*0.5+0.5)*sw, sy=(0.5-ndcy*0.5)*sh;
        double h=fmax(8.0, sh*1.4/fmax(xf,1.0)), w=h*0.45;
        gCharN++;
        if (nb < 64) {
            VkItem *it = &gItems[nb++];
            it->x = (float)(sx - w / 2.0); it->y = (float)(sy - h); it->w = (float)w; it->h = (float)h;
            float hp = gkf(a + 0x1060), hpm = gkf(a + 0x1068);
            it->hp = (hpm > 0.0f && hp >= 0.0f) ? fminf(1.0f, hp / hpm) : -1.0f;
            it->dist = (float)d;
            uint32_t team = gk32(a + 0xB78);
            it->enemy = (gLocalTeam < 0) || ((int32_t)team != gLocalTeam);
            strncpy(it->name, nm.UTF8String ?: "", sizeof(it->name) - 1);
            it->name[sizeof(it->name) - 1] = 0;
        }
        if (gReadErr > 16) break;
    }
    gItemCount = nb;
    if ((gTick % 20) == 0) rl_log(@"[ov] char=%d box=%d fov=%.1f err=%d fps=%d pid=%d att=%d", gCharN, nb, fov, gReadErr, gFps, gGamePid, gAttached);
    gTick++;
}

// ---------------- UI 侧（tweak 队列） ----------------
static UIWindowScene *vkesp_scene(void) {
    UIWindowScene *best = nil; int bestScore = -1;
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if (![s isKindOfClass:[UIWindowScene class]]) continue;
        int score = (s.activationState == UISceneActivationStateForegroundActive ? 1 : 0) +
                    ([s.session.role isEqualToString:UIWindowSceneSessionRoleApplication] ? 2 : 0);
        if (score > bestScore) { bestScore = score; best = (UIWindowScene *)s; }
    }
    return best;
}

static void vkesp_update_screen(BOOL force) {
    static int calls;
    if (!force && (calls++ % 15)) return;
    @try {
        double w = 0, h = 0;
        UIWindowScene *scene = vkesp_scene();
        if (scene) { CGRect cb = scene.coordinateSpace.bounds; if (cb.size.width > 1 && cb.size.height > 1) { w = cb.size.width; h = cb.size.height; } }
        if (w < 1 || h < 1) {
            UIScreen *sc = [UIScreen mainScreen]; CGRect b = sc.bounds;
            if (b.size.width > 1 && b.size.height > 1) { w = b.size.width; h = b.size.height; }
        }
        if (w < 1 || h < 1) {
            NSArray *wins = rl_find_views("UIWindow");
            for (id win in wins) { CGRect f = [win frame]; if (f.size.width > 1 && f.size.height > 1) { w = f.size.width; h = f.size.height; break; } }
        }
        if (w > 1 && h > 1 && (fabs(w - gScreenW) > 0.5 || fabs(h - gScreenH) > 0.5)) {
            gScreenW = w; gScreenH = h;
            rl_log(@"[ov] screen %.0fx%.0f", w, h);
        }
    } @catch (id e) { }
}

static UILabel *vkesp_label(int i) {
    if (!gLabels) gLabels = [NSMutableArray array];
    while ((int)gLabels.count <= i) {
        UILabel *l = [[UILabel alloc] init];
        l.font = [UIFont monospacedSystemFontOfSize:9 weight:UIFontWeightBold];
        l.textAlignment = NSTextAlignmentCenter;
        l.backgroundColor = [UIColor clearColor];
        l.hidden = YES;
        [gWin addSubview:l];
        [gLabels addObject:l];
    }
    return gLabels[i];
}

// 框形状：0 方框，1 四角，2 圆角
static void vkesp_add_shape(UIBezierPath *p, CGRect b, int shape) {
    if (shape == 1) {
        CGFloat len = MIN(b.size.width, b.size.height) * 0.28; if (len < 4.0) len = 4.0;
        CGFloat x0 = CGRectGetMinX(b), x1 = CGRectGetMaxX(b), y0 = CGRectGetMinY(b), y1 = CGRectGetMaxY(b);
        [p moveToPoint:CGPointMake(x0, y0 + len)]; [p addLineToPoint:CGPointMake(x0, y0)]; [p addLineToPoint:CGPointMake(x0 + len, y0)];
        [p moveToPoint:CGPointMake(x1 - len, y0)]; [p addLineToPoint:CGPointMake(x1, y0)]; [p addLineToPoint:CGPointMake(x1, y0 + len)];
        [p moveToPoint:CGPointMake(x1, y1 - len)]; [p addLineToPoint:CGPointMake(x1, y1)]; [p addLineToPoint:CGPointMake(x1 - len, y1)];
        [p moveToPoint:CGPointMake(x0 + len, y1)]; [p addLineToPoint:CGPointMake(x0, y1)]; [p addLineToPoint:CGPointMake(x0, y1 - len)];
    } else if (shape == 2) {
        CGFloat r = MIN(b.size.width, b.size.height) * 0.22; if (r > 10.0) r = 10.0; if (r < 2.0) r = 2.0;
        [p appendPath:[UIBezierPath bezierPathWithRoundedRect:b cornerRadius:r]];
    } else {
        [p appendPath:[UIBezierPath bezierPathWithRect:b]];
    }
}

static void vkesp_draw(void) {
    VkItem items[64]; int n = gItemCount; if (n < 0) n = 0; if (n > 64) n = 64;
    for (int i = 0; i < n; i++) items[i] = gItems[i];
    @try {
        if (!gWin) {
            vkesp_update_screen(YES);
            if (gScreenW < 1 || gScreenH < 1) { gScreenW = 402.0; gScreenH = 874.0; }
            UIWindowScene *scene = vkesp_scene();
            gWin = scene ? [[UIWindow alloc] initWithWindowScene:scene] : [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, gScreenW, gScreenH)];
            gWin.frame = CGRectMake(0, 0, gScreenW, gScreenH);
            gWin.windowLevel = 1000000.0; gWin.backgroundColor = [UIColor clearColor]; gWin.userInteractionEnabled = NO;
            gGlow = [CAShapeLayer layer]; gGlow.fillColor = [UIColor clearColor].CGColor;
            gHalo = [CAShapeLayer layer]; gHalo.fillColor = [UIColor clearColor].CGColor; gHalo.strokeColor = [UIColor colorWithWhite:0 alpha:0.85].CGColor;
            gFill = [CAShapeLayer layer]; gFill.strokeColor = [UIColor clearColor].CGColor;
            gBoxE = [CAShapeLayer layer]; gBoxE.fillColor = [UIColor clearColor].CGColor;
            gBoxN = [CAShapeLayer layer]; gBoxN.fillColor = [UIColor clearColor].CGColor;
            gSegBg = [CAShapeLayer layer]; gSegBg.fillColor = [UIColor colorWithWhite:0 alpha:0.55].CGColor; gSegBg.strokeColor = [UIColor clearColor].CGColor;
            gSegFg = [CAShapeLayer layer]; gSegFg.strokeColor = [UIColor clearColor].CGColor;
            gRingBg = [CAShapeLayer layer]; gRingBg.fillColor = [UIColor clearColor].CGColor; gRingBg.lineCap = kCALineCapRound;

            gRingFg = [CAShapeLayer layer]; gRingFg.fillColor = [UIColor clearColor].CGColor; gRingFg.lineCap = kCALineCapRound;
            gLineHalo = [CAShapeLayer layer]; gLineHalo.fillColor = [UIColor clearColor].CGColor; gLineHalo.strokeColor = [UIColor colorWithWhite:0 alpha:0.8].CGColor;
            gLineL = [CAShapeLayer layer]; gLineL.fillColor = [UIColor clearColor].CGColor;
            gAlertL = [CAShapeLayer layer]; gAlertL.strokeColor = [UIColor clearColor].CGColor;
            [gWin.layer addSublayer:gGlow]; [gWin.layer addSublayer:gLineHalo]; [gWin.layer addSublayer:gLineL];
            [gWin.layer addSublayer:gHalo]; [gWin.layer addSublayer:gFill]; [gWin.layer addSublayer:gBoxE]; [gWin.layer addSublayer:gBoxN];
            [gWin.layer addSublayer:gSegBg]; [gWin.layer addSublayer:gSegFg]; [gWin.layer addSublayer:gRingBg]; [gWin.layer addSublayer:gRingFg];
            [gWin.layer addSublayer:gAlertL];
            gWin.hidden = NO;
            rl_log(@"[ov] window ready (scene=%d, %.0fx%.0f)", scene ? 1 : 0, gScreenW, gScreenH);
        }
        vkesp_update_screen(NO);

        UIColor *tc = vkesp_theme(gTheme);
        UIColor *hpc = vkesp_hpcolor(gHpColor);
        if (!gTeamColor) gTeamColor = [UIColor colorWithRed:1.0 green:0.83 blue:0.0 alpha:1.0];
        double alpha = gOpacity, hpa = gHpOpacity;
        gBoxE.lineWidth = gBoxW; gBoxE.strokeColor = [tc colorWithAlphaComponent:(CGFloat)alpha].CGColor;
        gBoxN.lineWidth = gBoxW; gBoxN.strokeColor = [gTeamColor colorWithAlphaComponent:(CGFloat)alpha].CGColor;
        gGlow.lineWidth = gBoxW * 3.2; gGlow.strokeColor = [tc colorWithAlphaComponent:(CGFloat)(alpha * 0.22)].CGColor;
        gHalo.lineWidth = gBoxW + 3.0;
        gFill.fillColor = [tc colorWithAlphaComponent:(CGFloat)(alpha * 0.12)].CGColor;
        gLineL.lineWidth = gLineW; gLineL.strokeColor = [tc colorWithAlphaComponent:(CGFloat)alpha].CGColor;
        gLineHalo.lineWidth = gLineW + 2.4;
        gSegFg.fillColor = [hpc colorWithAlphaComponent:(CGFloat)hpa].CGColor;
        gRingBg.lineWidth = gHpW; gRingFg.lineWidth = gHpW;
        gRingFg.strokeColor = [hpc colorWithAlphaComponent:(CGFloat)hpa].CGColor;
        gAlertL.fillColor = [UIColor colorWithRed:1.0 green:0.22 blue:0.19 alpha:(CGFloat)fmin(1.0, alpha + 0.15)].CGColor;

        UIBezierPath *pE=[UIBezierPath bezierPath], *pN=[UIBezierPath bezierPath], *pH=[UIBezierPath bezierPath], *pF=[UIBezierPath bezierPath],
                     *pLine=[UIBezierPath bezierPath], *pSB=[UIBezierPath bezierPath], *pSF=[UIBezierPath bezierPath],
                     *pRb=[UIBezierPath bezierPath], *pRf=[UIBezierPath bezierPath], *pA=[UIBezierPath bezierPath];
        int li = 0;
        CGFloat nameFont = (CGFloat)gFontSize, smallFont = (CGFloat)fmax(8.0, gFontSize - 3.0), ringFont = (CGFloat)fmax(7.0, gFontSize - 5.0);
        for (int i = 0; i < n; i++) {
            VkItem *it = &items[i];
            if (it->x != it->x || it->y != it->y || it->w != it->w || it->h != it->h) continue;
            CGRect b = CGRectMake(it->x, it->y, it->w, it->h);
            BOOL yellow = gTeam && !it->enemy;
            if (gBox) {
                UIBezierPath *bp = yellow ? pN : pE;
                vkesp_add_shape(bp, b, gShape);
                if (gStroke) vkesp_add_shape(pH, b, gShape);
                if (gFrame == 2) vkesp_add_shape(pF, b, gShape);
                if (gFrame == 3) {
                    CGRect bi = CGRectInset(b, 3.0, 3.0);
                    if (bi.size.width > 5.0 && bi.size.height > 5.0) { vkesp_add_shape(bp, bi, gShape); if (gStroke) vkesp_add_shape(pH, bi, gShape); }
                }
            }
            if (gHp && it->hp >= 0.0f) {
                CGFloat hp = it->hp; if (hp > 1.0) hp = 1.0;
                if (gHpStyle == 0) {                     // 百分比
                    if (li < 120) {
                        UILabel *l = vkesp_label(li++);
                        l.text = [NSString stringWithFormat:@"%.0f%%", hp * 100.0];
                        l.font = [UIFont monospacedSystemFontOfSize:smallFont weight:UIFontWeightBold];
                        l.textAlignment = NSTextAlignmentLeft;
                        l.textColor = [hpc colorWithAlphaComponent:(CGFloat)hpa];
                        l.frame = CGRectMake(CGRectGetMaxX(b) + 3.0, b.origin.y - 1.0, 48.0, 14.0);
                        l.hidden = NO;
                    }
                } else if (gHpStyle == 1) {              // 圆环
                    CGFloat r = MIN(b.size.width, b.size.height) * 0.24; if (r < 8.0) r = 8.0; if (r > 14.0) r = 14.0;
                    CGPoint ctr = CGPointMake(b.origin.x, b.origin.y);
                    [pRb appendPath:[UIBezierPath bezierPathWithArcCenter:ctr radius:r startAngle:0.0 endAngle:(CGFloat)(M_PI * 2.0) clockwise:YES]];
                    if (hp > 0.02) [pRf appendPath:[UIBezierPath bezierPathWithArcCenter:ctr radius:r startAngle:(CGFloat)(-M_PI / 2.0) endAngle:(CGFloat)(-M_PI / 2.0 + M_PI * 2.0 * hp) clockwise:YES]];
                    if (li < 120) {
                        UILabel *l = vkesp_label(li++);
                        l.text = [NSString stringWithFormat:@"%.0f", hp * 100.0];
                        l.font = [UIFont monospacedSystemFontOfSize:ringFont weight:UIFontWeightBold];
                        l.textAlignment = NSTextAlignmentCenter;
                        l.textColor = [hpc colorWithAlphaComponent:(CGFloat)hpa];
                        l.frame = CGRectMake(ctr.x - r, ctr.y - r, 2.0 * r, 2.0 * r);
                        l.hidden = NO;
                    }
                } else {                                 // 分段
                    int segs = 5; CGFloat gap = 2.0, segW = (CGFloat)gHpW + 0.5;
                    CGFloat x = b.origin.x - segW - 4.0;
                    CGFloat sh = (b.size.height - gap * (segs - 1)) / segs;
                    if (sh >= 1.5) {
                        int on = (int)lround(hp * segs); if (on > segs) on = segs;
                        for (int k = 0; k < segs; k++) {
                            CGRect sr = CGRectMake(x, b.origin.y + (segs - 1 - k) * (sh + gap), segW, sh);
                            [pSB appendPath:[UIBezierPath bezierPathWithRect:sr]];
                            if (k < on) [pSF appendPath:[UIBezierPath bezierPathWithRect:sr]];
                        }
                    }
                }
            }
            if (gLine) {
                CGPoint from = CGPointMake(gScreenW / 2.0, gScreenH);
                CGPoint to = CGPointMake(CGRectGetMidX(b), CGRectGetMaxY(b));
                [pLine moveToPoint:from]; [pLine addLineToPoint:to];
                if (gStroke) { [pH moveToPoint:from]; [pH addLineToPoint:to]; }
            }
            if (gAlert && it->enemy && it->dist <= gAlertDist) {
                CGFloat mx = CGRectGetMidX(b);
                [pA moveToPoint:CGPointMake(mx, b.origin.y - 3.0)];
                [pA addLineToPoint:CGPointMake(mx - 6.0, b.origin.y - 12.0)];
                [pA addLineToPoint:CGPointMake(mx + 6.0, b.origin.y - 12.0)];
                [pA closePath];
            }
            if (gName && it->name[0] && li < 120) {
                UILabel *l = vkesp_label(li++);
                l.text = [NSString stringWithUTF8String:it->name];
                l.font = [UIFont monospacedSystemFontOfSize:nameFont weight:UIFontWeightBold];
                l.textAlignment = NSTextAlignmentCenter;
                l.textColor = [(yellow ? gTeamColor : tc) colorWithAlphaComponent:(CGFloat)alpha];
                l.frame = CGRectMake(b.origin.x - 30.0, b.origin.y - (nameFont + 3.0), b.size.width + 60.0, nameFont + 2.0);
                l.hidden = NO;
            }
            if (gDist && li < 120) {
                UILabel *l = vkesp_label(li++);
                l.text = [NSString stringWithFormat:@"%.0fm", it->dist];
                l.font = [UIFont monospacedSystemFontOfSize:smallFont weight:UIFontWeightBold];
                l.textAlignment = NSTextAlignmentCenter;
                l.textColor = [tc colorWithAlphaComponent:(CGFloat)alpha];
                l.frame = CGRectMake(b.origin.x - 10.0, CGRectGetMaxY(b) + 2.0, b.size.width + 20.0, smallFont + 2.0);
                l.hidden = NO;
            }
        }
        for (int k = li; k < (int)gLabels.count; k++) ((UILabel *)gLabels[k]).hidden = YES;
        gBoxE.path = pE.CGPath; gBoxN.path = pN.CGPath;
        gHalo.path = gStroke ? pH.CGPath : nil;
        if (gFrame == 1) { gGlow.path = pE.isEmpty ? (pN.isEmpty ? nil : pN.CGPath) : pE.CGPath; } else gGlow.path = nil;
        gFill.path = (gFrame == 2) ? pF.CGPath : nil;
        gLineL.path = pLine.CGPath; gLineHalo.path = gStroke ? pLine.CGPath : nil;
        gSegBg.path = pSB.CGPath; gSegFg.path = pSF.CGPath;
        gRingBg.path = pRb.CGPath; gRingFg.path = pRf.CGPath;
        gAlertL.path = pA.CGPath;
        gWin.hidden = NO;

        // fps
        gFpsCount++;
        double now = vkesp_now();
        if (gFpsT0 <= 0) gFpsT0 = now;
        else if (now - gFpsT0 >= 1.0) { gFps = (int)lround(gFpsCount / (now - gFpsT0)); gFpsCount = 0; gFpsT0 = now; }

        // 插件设置页的「实时预览」数据（每 10 帧一次）
        if ((gDrawNo % 10) == 0) {
            NSMutableString *js = [NSMutableString stringWithFormat:@"{\"w\":%.0f,\"h\":%.0f,\"chars\":%d,\"n\":%d,\"fps\":%d,\"pid\":%d,\"att\":%d,\"err\":%d,\"tick\":%d,\"b\":[", gScreenW, gScreenH, gCharN, n, gFps, gGamePid, gAttached, gReadErr, gTick];
            int lim = n < 32 ? n : 32;
            for (int i = 0; i < lim; i++) {
                VkItem *it = &items[i];
                if (i) [js appendString:@","];
                [js appendFormat:@"[%.1f,%.1f,%.1f,%.1f,%d,%.2f,%.0f]", it->x, it->y, it->w, it->h, it->enemy, it->hp, it->dist];
            }
            [js appendString:@"]}"];
            van_preview_set(js);
        }
        gDrawNo++;
    } @catch (id e) { rl_log(@"[ov] draw exception: %@", e); }
}

static void vkesp_session(void) {          // 在 kernel_run 会话里、pthread 上
    while (gRun) {
        double t0 = vkesp_now();
        vkesp_read();
        if (!gDrawBusy) { gDrawBusy = 1; dispatch_async(rl_tweak_queue(), ^{ vkesp_draw(); gDrawBusy = 0; }); }
        int fps = gScanFps; if (fps < 15) fps = 30; if (fps > 240) fps = 120;
        double ms = 1000.0 / (double)fps - (vkesp_now() - t0) * 1000.0;
        if (ms < 1.0) ms = 1.0;
        usleep((useconds_t)(ms * 1000.0));
    }
}

static void *vkesp_thread(void *arg) {
    @autoreleasepool {
        int rc = kernel_run(vkesp_session);
        rl_log(@"[ov] kernel_run returned %d", rc);
    }
    gStarted = 0;
    return NULL;
}

static void vkesp_retry(void);
static void vkesp_ensure(void) {
    if (gStarted) return;
    gStarted = 1; gRun = 1;
    if (pthread_create(&gThread, NULL, vkesp_thread, NULL) != 0) { gStarted = 0; rl_log(@"[ov] pthread_create failed"); }
}
static void vkesp_retry(void) {
    vkesp_ensure();
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ vkesp_retry(); });
}

__attribute__((constructor)) static void vkesp_ctor(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        rl_log(@"[ov] VkEsp ctor start");
        vkesp_retry();
    });
}
