// VkEsp_Tweak.x — jinsb native tweak（Van和平精英）S3c
// 读链：用户态 sysctl 找 ShadowTrackerExtra 的 pid → 内核 allproc（fc_proc_by_pid）→
//       proc→proc_ro→task→vm_map→pmap →（页表 + physical aperture）fc_game_kread 读游戏用户内存。
// 所有游戏指针先 uptr() 校验，fc_game_kread 返回非 0 就计数并放弃本帧；内核指针先 fc_strip()。
// 开关/样式走 jinsb 的 tweak prefs（rl_pref_*，Prefs.m "VkEsp" schema）；预览 JSON 走 van_preview_set()。
@import UIKit;
#import "RLTweak.h"
#import "Kernel.h"
#include <pthread.h>
#include <unistd.h>
#include <string.h>
#include <math.h>
#include <sys/sysctl.h>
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
static CAShapeLayer *gBoxE, *gBoxN, *gHpBg, *gHpFg, *gLineL, *gAlertL;
static NSMutableArray<UILabel *> *gLabels;
static volatile int gRun;
static int gStarted;
static pthread_t gThread;
static uint64_t gBase, gGnames, gLocalPawn;
static int32_t gLocalTeam = -1;
static int32_t gGamePid = -1;
static int gAttached;
static int gReadErr;
static int gDrawNo;
static double gScreenW = 402.0, gScreenH = 874.0;
static VkItem gItems[64];
static int gItemCount;
static int gTick;
static int gCharN;
static BOOL gBox=YES, gName=YES, gHp=YES, gDist=YES, gLine=YES, gAlert=NO, gTeam=YES;
static double gBoxW=2.0, gLineW=1.5, gHpW=3.0, gMaxDist=200.0, gAlertDist=30.0;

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
// LSApplicationWorkspace 兜底（SpringBoard 代理）
@interface NSObject (VanLS)
+ (id)defaultWorkspace;
- (id)applicationWithBundleIdentifier:(NSString *)bundle;
- (id)processState;
- (int)pid;
@end

static int32_t vkesp_pid_from_libproc(void) {
    int (*listpids)(void *, int) = (int (*)(void *, int))dlsym(RTLD_DEFAULT, "proc_listallpids");
    int (*pidpath)(int, void *, uint32_t) = (int (*)(int, void *, uint32_t))dlsym(RTLD_DEFAULT, "proc_pidpath");
    if (!listpids || !pidpath) {
        void *h = dlopen("/usr/lib/libproc.dylib", RTLD_LAZY);
        if (!h) h = dlopen("/usr/lib/system/libproc.dylib", RTLD_LAZY);
        if (h) {
            if (!listpids) listpids = (int (*)(void *, int))dlsym(h, "proc_listallpids");
            if (!pidpath) pidpath = (int (*)(int, void *, uint32_t))dlsym(h, "proc_pidpath");
        }
    }
    if (!listpids || !pidpath) return -1;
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
            if (pidpath(pids[i], path, (uint32_t)sizeof(path)) <= 0) continue;
            if (strcasestr(path, "shadowtracker") || strcasestr(path, "pubgm") || strcasestr(path, "tmgp") || strcasestr(path, "gameforpeace")) { found = pids[i]; break; }
        }
    }
    free(pids);
    return found;
}

static int32_t vkesp_pid_from_ls(NSString *bundle) {
    @try {
        id ws = [(id)rl_getClass("LSApplicationWorkspace") defaultWorkspace];
        if (!ws) return -1;
        id app = [ws applicationWithBundleIdentifier:bundle];
        if (!app) return -1;
        id st = [app processState];
        if (!st) return -1;
        int p = [st pid];
        return p > 0 ? p : -1;
    } @catch (id e) { return -1; }
}

static int32_t vkesp_find_game_pid(void) {
    static int tries;
    tries++;
    BOOL verbose = (tries == 1 || (tries % 10) == 0);
    int mib[4] = { CTL_KERN, KERN_PROC, KERN_PROC_ALL, 0 };
    size_t len = 0;
    errno = 0;
    int e1 = sysctl(mib, 4, NULL, &len, NULL, 0);
    int err1 = errno;
    if (verbose) rl_log(@"[ov] sysctl len=%zu e1=%d errno=%d", len, e1, err1);
    if (e1 == 0 && len > 0) {
        struct kinfo_proc *kp = (struct kinfo_proc *)malloc(len);
        if (kp) {
            errno = 0;
            int e2 = sysctl(mib, 4, kp, &len, NULL, 0);
            if (e2 == 0) {
                int n = (int)(len / sizeof(*kp));
                int32_t found = -1;
                NSMutableString *names = [NSMutableString string];
                for (int i = 0; i < n; i++) {
                    const char *c = kp[i].kp_proc.p_comm;
                    int32_t pid = kp[i].kp_proc.p_pid;
                    if (verbose && i < 30) [names appendFormat:@"%s(%d) ", (c && c[0]) ? c : "?", pid];
                    if (c && c[0] && (strcasestr(c, "shadow") || strcasestr(c, "pubg") || strcasestr(c, "tmgp") || strcasestr(c, "gamefor") || strcasestr(c, "peace"))) { if (found < 0) found = pid; }
                }
                if (verbose) rl_log(@"[ov] pids n=%d: %@", n, names);
                free(kp);
                if (found > 0) { if (verbose) rl_log(@"[ov] pid from sysctl=%d", found); return found; }
            } else {
                if (verbose) rl_log(@"[ov] sysctl 2nd e2=%d errno=%d", e2, errno);
                free(kp);
            }
        }
    }
    int32_t p = vkesp_pid_from_libproc();
    if (p > 0) { rl_log(@"[ov] pid from libproc=%d", p); return p; }
    NSArray<NSString *> *bundles = @[@"com.tencent.tmgp.pubgmhd", @"com.tencent.tmgp.pubgm", @"com.tencent.ig", @"com.rekoo.pubgm"];
    for (NSString *b in bundles) {
        int32_t q = vkesp_pid_from_ls(b);
        if (q > 0) { rl_log(@"[ov] pid from LS %@ = %d", b, q); return q; }
    }
    if (verbose) rl_log(@"[ov] game pid not found yet (sysctl err=%d len=%zu)", err1, len);
    return -1;
}

// ---------------- 内核侧：只在 pthread 上跑（kernel_run 会话内，不用 SpringBoard 桥） ----------------
static void vkesp_read(void) {
    gBox   = rl_pref_bool("VkEsp", "box");
    gName  = rl_pref_bool("VkEsp", "name");
    gHp    = rl_pref_bool("VkEsp", "hp");
    gDist  = rl_pref_bool("VkEsp", "dist");
    gLine  = rl_pref_bool("VkEsp", "line");
    gAlert = rl_pref_bool("VkEsp", "alert");
    gTeam  = rl_pref_bool("VkEsp", "team");
    gBoxW = rl_pref_double("VkEsp", "boxWidth"); if (gBoxW < 0.5) gBoxW = 2.0;
    gLineW = rl_pref_double("VkEsp", "lineWidth"); if (gLineW < 0.5) gLineW = 1.5;
    gHpW = rl_pref_double("VkEsp", "hpWidth"); if (gHpW < 1.0) gHpW = 3.0;
    gMaxDist = rl_pref_double("VkEsp", "maxDist"); if (gMaxDist < 10.0) gMaxDist = 200.0;
    gAlertDist = rl_pref_double("VkEsp", "alertDist"); if (gAlertDist < 2.0) gAlertDist = 30.0;

    if (!gAttached) {
        if (gGamePid < 0 && (gTick % 20) == 0) { gGamePid = vkesp_find_game_pid(); rl_log(@"[ov] game pid=%d", gGamePid); }
        if (gGamePid > 0) {
            int rc = fc_game_attach(gGamePid);
            if (rc == 0) { gAttached = 1; rl_log(@"[ov] game attached pid=%d", gGamePid); }
            else if ((gTick % 20) == 0) rl_log(@"[ov] fc_game_attach(%d) rc=%d", gGamePid, rc);
        }
        if (!gAttached) { gTick++; return; }
    }
    if (!gBase) {
        gBase = fc_game_base();
        if (gBase) rl_log(@"[ov] game gBase=0x%llx", gBase);
        else { if ((gTick % 20) == 0) rl_log(@"[ov] game base not found"); gTick++; return; }
    }
    gReadErr = 0;
    gItemCount = 0; gCharN = 0;
    if (!gGnames) gGnames = gk64(gBase + 0x12886D28);
    uint64_t world = gk64(gBase + 0x11CEA348);
    if (!uptr(world)) { if ((gTick % 20) == 0) rl_log(@"[ov] GWorld=0 (gBase=0x%llx err=%d)", gBase, gReadErr); gTick++; return; }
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
    if ((gTick % 20) == 0) rl_log(@"[ov] char=%d box=%d fov=%.1f err=%d", gCharN, nb, fov, gReadErr);
    gTick++;
}

// ---------------- UI 侧：只在 tweak 队列上跑 ----------------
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

static void vkesp_draw(void) {
    VkItem items[64]; int n = gItemCount; if (n < 0) n = 0; if (n > 64) n = 64;
    for (int i = 0; i < n; i++) items[i] = gItems[i];
    @try {
        if (!gWin) {
            UIScreen *screen = [UIScreen mainScreen];
            gScreenW = screen.bounds.size.width; gScreenH = screen.bounds.size.height;
            UIWindowScene *scene = vkesp_scene();
            gWin = scene ? [[UIWindow alloc] initWithWindowScene:scene] : [[UIWindow alloc] initWithFrame:screen.bounds];
            gWin.frame = screen.bounds; gWin.windowLevel = 1000000.0; gWin.backgroundColor = [UIColor clearColor]; gWin.userInteractionEnabled = NO;
            gBoxE = [CAShapeLayer layer]; gBoxE.fillColor = [UIColor clearColor].CGColor; gBoxE.strokeColor = [UIColor colorWithRed:0.0 green:1.0 blue:0.5 alpha:1.0].CGColor;
            gBoxN = [CAShapeLayer layer]; gBoxN.fillColor = [UIColor clearColor].CGColor; gBoxN.strokeColor = [UIColor colorWithRed:1.0 green:0.83 blue:0.0 alpha:1.0].CGColor;
            gHpBg = [CAShapeLayer layer]; gHpBg.fillColor = [UIColor colorWithWhite:0.0 alpha:0.65].CGColor; gHpBg.strokeColor = [UIColor clearColor].CGColor;
            gHpFg = [CAShapeLayer layer]; gHpFg.fillColor = [UIColor colorWithRed:0.0 green:1.0 blue:0.5 alpha:1.0].CGColor; gHpFg.strokeColor = [UIColor clearColor].CGColor;
            gLineL = [CAShapeLayer layer]; gLineL.fillColor = [UIColor clearColor].CGColor; gLineL.strokeColor = [UIColor colorWithRed:0.0 green:0.9 blue:1.0 alpha:1.0].CGColor;
            gAlertL = [CAShapeLayer layer]; gAlertL.fillColor = [UIColor colorWithRed:1.0 green:0.22 blue:0.19 alpha:1.0].CGColor; gAlertL.strokeColor = [UIColor clearColor].CGColor;
            [gWin.layer addSublayer:gBoxE]; [gWin.layer addSublayer:gBoxN]; [gWin.layer addSublayer:gHpBg];
            [gWin.layer addSublayer:gHpFg]; [gWin.layer addSublayer:gLineL]; [gWin.layer addSublayer:gAlertL];
            gWin.hidden = NO;
            rl_log(@"[ov] window ready (scene=%d, %.0fx%.0f)", scene ? 1 : 0, gScreenW, gScreenH);
        }
        gBoxE.lineWidth = gBoxW; gBoxN.lineWidth = gBoxW; gLineL.lineWidth = gLineW; gAlertL.lineWidth = 1.0;
        UIBezierPath *pe=[UIBezierPath bezierPath], *pn=[UIBezierPath bezierPath], *phb=[UIBezierPath bezierPath], *phf=[UIBezierPath bezierPath], *pl=[UIBezierPath bezierPath], *pa=[UIBezierPath bezierPath];
        int li = 0;
        for (int i = 0; i < n; i++) {
            VkItem *it = &items[i];
            CGRect b = CGRectMake(it->x, it->y, it->w, it->h);
            BOOL yellow = gTeam && !it->enemy;
            if (gBox) {
                UIBezierPath *bp = [UIBezierPath bezierPathWithRect:b];
                if (yellow) [pn appendPath:bp]; else [pe appendPath:bp];
            }
            if (gHp && it->hp >= 0.0f) {
                CGRect hb = CGRectMake(b.origin.x - gHpW - 3.0, b.origin.y, gHpW, b.size.height);
                CGFloat fh = b.size.height * (CGFloat)it->hp;
                CGRect hf = CGRectMake(hb.origin.x, hb.origin.y + b.size.height - fh, hb.size.width, fh);
                [phb appendPath:[UIBezierPath bezierPathWithRect:hb]];
                [phf appendPath:[UIBezierPath bezierPathWithRect:hf]];
            }
            if (gLine) {
                [pl moveToPoint:CGPointMake(gScreenW / 2.0, gScreenH)];
                [pl addLineToPoint:CGPointMake(CGRectGetMidX(b), CGRectGetMaxY(b))];
            }
            if (gAlert && it->enemy && it->dist <= gAlertDist) {
                [pa moveToPoint:CGPointMake(CGRectGetMidX(b), b.origin.y - 3.0)];
                [pa addLineToPoint:CGPointMake(CGRectGetMidX(b) - 6.0, b.origin.y - 12.0)];
                [pa addLineToPoint:CGPointMake(CGRectGetMidX(b) + 6.0, b.origin.y - 12.0)];
                [pa closePath];
            }
            if (gName && it->name[0] && li < 120) {
                UILabel *l = vkesp_label(li++);
                l.text = [NSString stringWithUTF8String:it->name];
                l.textColor = yellow ? [UIColor colorWithRed:1.0 green:0.83 blue:0.0 alpha:1.0] : [UIColor colorWithRed:0.0 green:1.0 blue:0.5 alpha:1.0];
                l.frame = CGRectMake(b.origin.x - 30.0, b.origin.y - 14.0, b.size.width + 60.0, 12.0);
                l.hidden = NO;
            }
            if (gDist && li < 120) {
                UILabel *l = vkesp_label(li++);
                l.text = [NSString stringWithFormat:@"%.0fm", it->dist];
                l.textColor = [UIColor colorWithRed:0.0 green:0.9 blue:1.0 alpha:1.0];
                l.frame = CGRectMake(b.origin.x - 10.0, CGRectGetMaxY(b) + 2.0, b.size.width + 20.0, 12.0);
                l.hidden = NO;
            }
        }
        for (int k = li; k < (int)gLabels.count; k++) ((UILabel *)gLabels[k]).hidden = YES;
        gBoxE.path = pe.CGPath; gBoxN.path = pn.CGPath; gHpBg.path = phb.CGPath; gHpFg.path = phf.CGPath; gLineL.path = pl.CGPath; gAlertL.path = pa.CGPath;
        gWin.hidden = NO;
        // 插件设置页的「小窗口实时预览」数据（每 10 帧一次）
        if ((gDrawNo % 10) == 0) {
            NSMutableString *js = [NSMutableString stringWithFormat:@"{\"w\":%.0f,\"h\":%.0f,\"chars\":%d,\"n\":%d,\"b\":[", gScreenW, gScreenH, gCharN, n];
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
        vkesp_read();
        dispatch_async(rl_tweak_queue(), ^{ vkesp_draw(); });
        usleep(50000);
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
