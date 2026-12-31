// VkEsp_Tweak.x — jinsb native tweak（Van和平精英）：读（fc_kread 链）+ 算（W2S 矩阵）+ 画（SpringBoard UIWindow/CAShapeLayer）
// 开关/样式走 jinsb 的 tweak prefs（rl_pref_*，Prefs.m 里 "VkEsp" 的 schema）：
//   box / name / hp / dist / line / alert / team / boxWidth / lineWidth / hpWidth / maxDist / alertDist
// 结构：ctor 起来后在 pthread 里开一次 kernel_run 会话（kernel_run 会开/关内核读写，不能每帧调）；
// 读循环在 pthread 里跑（只用局部类/纯 C，不碰 SpringBoard 桥），每次把算好的项 dispatch 到 tweak 队列绘制。
@import UIKit;
#import "RLTweak.h"
#import "Kernel.h"
#include <pthread.h>
#include <unistd.h>
#include <string.h>
#include <math.h>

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
static double gScreenW = 402.0, gScreenH = 874.0;
static VkItem gItems[64];
static int gItemCount;
static int gTick;
static int gCharN;
static BOOL gBox=YES, gName=YES, gHp=YES, gDist=YES, gLine=YES, gAlert=NO, gTeam=YES;
static double gBoxW=2.0, gLineW=1.5, gHpW=3.0, gMaxDist=200.0, gAlertDist=30.0;

static inline uint64_t  rd64(uint64_t a){ uint64_t v=0; fc_kread(a,&v,8); return v; }
static inline uint32_t  rd32(uint64_t a){ uint32_t v=0; fc_kread(a,&v,4); return v; }
static inline float     rdf (uint64_t a){ float f=0; fc_kread(a,&f,4); return f; }
static NSString *fname(uint64_t idx){
    if(!idx||!gGnames) return @"";
    uint64_t tbl = rd64(gGnames + (idx/0x4000)*8); if(!tbl) return @"";
    uint64_t e = rd64(tbl + (idx%0x4000)*8); if(!e) return @"";
    char b[33]={0}; fc_kread(e+0x10,b,32);
    return [NSString stringWithUTF8String:b] ?: @"";
}
static int isChar(NSString *n){
    NSString *l = n.lowercaseString;
    return ([l containsString:@"stextra"] && [l containsString:@"char"]) || [l containsString:@"simplechar"] || [l containsString:@"trainplayerpawn"] || [l containsString:@"chara"];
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

    if (!gBase) {
        // 主 image base：proc→proc_ro(0x18)→task(0x08)→map(0x28)→hdr(0x00)→entry(+0x10 start/+0x18 end,+0x08 next)
        uint64_t proc = fc_proc();
        uint64_t procro = proc ? rd64(proc+0x18) : 0;
        uint64_t task = procro ? rd64(procro+0x8) : 0;
        uint64_t map = task ? rd64(task+0x28) : 0;
        uint64_t ent = map ? rd64(map+0x0) : 0;
        for (int i = 0; i < 4096 && (ent>>40)==0xfffffeULL; i++) {
            uint64_t st = rd64(ent+0x10), en = rd64(ent+0x18);
            if (en > st && (en-st) >= 0x8000 && (en-st) <= 0x20000000ULL && rd32(st) == 0xfeedfacf) { gBase = st; break; }
            uint64_t nx = rd64(ent+0x8); if (!nx || nx == ent) break; ent = nx;
        }
        rl_log(@"[ov] gBase=0x%llx (proc=0x%llx map=0x%llx)", gBase, proc, map);
    }
    gItemCount = 0; gCharN = 0;
    if (!gGnames && gBase) gGnames = rd64(gBase + 0x12886D28);
    uint64_t world = gBase ? rd64(gBase + 0x11CEA348) : 0;
    if (!world) { if ((gTick % 20) == 0) rl_log(@"[ov] GWorld=0 (gBase=0x%llx)", gBase); gTick++; return; }
    uint64_t lvl = rd64(world+0x30); if((lvl>>40)!=0xfffffeULL) lvl = rd64(world+0xB8);
    if((lvl>>40)!=0xfffffeULL){ uint64_t la=rd64(world+0xA8); if(la){ lvl=rd64(la); } }
    if(!lvl) { if ((gTick % 20) == 0) rl_log(@"[ov] level 0"); gTick++; return; }
    uint64_t arr = rd64(lvl+0xA0); uint32_t num = rd32(lvl+0xA8);
    if(!arr||num==0||num>4096){ if ((gTick % 20) == 0) rl_log(@"[ov] actors bad %u", num); gTick++; return; }
    // 相机
    uint64_t cam=0;
    for(uint32_t i=0;i<num && i<256;i++){
        uint64_t a = rd64(arr + i*8); if((a>>40)!=0xfffffeULL) continue;
        uint32_t fi = rd32(a + 0x18);
        NSString *nm = fname(fi);
        if([nm.lowercaseString containsString:@"playercameramanager"]){ cam=a; break; }
    }
    if(!cam){ if ((gTick % 20) == 0) rl_log(@"[ov] cam not found"); gTick++; return; }
    float cx=rdf(cam+0x650), cy=rdf(cam+0x650+4), cz=rdf(cam+0x650+8);
    float pitch=rdf(cam+0x668), yaw=rdf(cam+0x66c), roll=rdf(cam+0x670); float fov=rdf(cam+0x680);
    if(!(fov>20&&fov<150)) { gTick++; return; }
    // 自己（PlayerController → Pawn → Team），用来分队色；读不到就全当敌人
    if (gLocalTeam < 0 && (gTick % 40) == 0) {
        uint64_t pc = 0;
        for (uint64_t o = 0; o < 0x800; o += 8) {
            uint64_t v = rd64(world + o); if ((v>>40) != 0xfffffeULL) continue;
            NSString *n = fname(rd32(v + 0x18)).lowercaseString;
            if ([n containsString:@"playercontroller"]) { pc = v; break; }
        }
        if (pc) {
            uint64_t pw = rd64(pc + 0x5D8); if ((pw>>40) != 0xfffffeULL) pw = rd64(pc + 0x5E8);
            if ((pw>>40) == 0xfffffeULL) {
                gLocalPawn = pw;
                uint32_t t = 0; fc_kread(pw + 0xB78, &t, 4);
                gLocalTeam = (int32_t)t;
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
        uint64_t a=rd64(arr+i*8); if((a>>40)!=0xfffffeULL) continue;
        if (a == gLocalPawn) continue;
        NSString *nm=fname(rd32(a+0x18)); if(!nm.length||!isChar(nm)) continue;
        float x=rdf(a+0x180), y=rdf(a+0x180+4), z=rdf(a+0x180+8);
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
            float hp = rdf(a + 0x1060), hpm = rdf(a + 0x1068);
            it->hp = (hpm > 0.0f && hp >= 0.0f) ? fminf(1.0f, hp / hpm) : -1.0f;
            it->dist = (float)d;
            uint32_t team = 0; fc_kread(a + 0xB78, &team, 4);
            it->enemy = (gLocalTeam < 0) || ((int32_t)team != gLocalTeam);
            strncpy(it->name, nm.UTF8String ?: "", sizeof(it->name) - 1);
            it->name[sizeof(it->name) - 1] = 0;
        }
    }
    gItemCount = nb;
    if ((gTick % 20) == 0) rl_log(@"[ov] char=%d box=%d fov=%.1f", gCharN, nb, fov);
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
