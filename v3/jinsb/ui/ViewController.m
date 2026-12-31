//  ViewController.m - Van: the "Van内核" tab. Dark console-style UI (black + neon green/cyan).
//  S4: 状态卡片（内核 / 注入 / 游戏 PID / 附加 / 人数·框 / 帧率）、快捷开关（VkEsp 主要开关）、自检、重连。
//  Launch arguments for unattended runs: "inject", "ktest" (kernel read/write self test), "respring".
#include <stdatomic.h>
#import "ViewController.h"
#import "Prefs.h"

#import "Kernel.h"
extern int inject_bootstrap(void);  // Inject.m
#import "Bridge.h"
#include <fcntl.h>
#include <sys/mount.h>
#include <mach/mach.h>
#include <objc/message.h>
extern int g_inj_local; extern int inject_local(void); extern int g_inj_ready; extern void rl_selftest(void);
static void inject_hook(void) { int r = inject_bootstrap(); app_log(r == 2 ? "[INJ] RESULT: target threads armed" : r ? "[INJ] RESULT: bootstrap failed" : "[INJ] RESULT: SpringBoard call channel ready"); }
static int gKernelOK;   // 1 after kernel_run() returned 0 (kernel read/write ready)

// jinsb 2.0.6「清理」：让 iOS 把以前注入留在 ANE 服务目录里的模型副本删掉（#68）
NSString *clean_old_models(void) {        // nil: started
    if (!g_rl_ready) return @"先点「注入」：清理要在 SpringBoard 里启动。";
    @try {
        id cls = (id)rl_getClass("_DASScheduler");
        SEL shared = NSSelectorFromString(@"sharedScheduler"), run = NSSelectorFromString(@"forceRunActivities:");
        id das = [cls respondsToSelector:shared] ? ((id (*)(id, SEL))objc_msgSend)(cls, shared) : nil;
        if (![das respondsToSelector:run]) return @"这个 iOS 版本没有这个清理。";
        ((void (*)(id, SEL, id))objc_msgSend)(das, run, @[@"com.apple.aned.danglingModelsGC"]);
    } @catch (id e) { return [e description]; }
    app_log("[CLEAN] iOS was asked to delete the old model copies. It does that by itself in the background and says nothing; copies younger than a day are kept.");
    // what can be seen from here: the free space（jinsb 2.0.7）
    struct statfs f; statfs(NSHomeDirectory().fileSystemRepresentation, &f); int64_t before = (int64_t)f.f_bavail * f.f_bsize;
    for (NSNumber *m in @[@1, @3, @5, @10]) dispatch_after(dispatch_time(DISPATCH_TIME_NOW, m.intValue * 60 * NSEC_PER_SEC), dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        struct statfs n; statfs(NSHomeDirectory().fileSystemRepresentation, &n); int64_t now = (int64_t)n.f_bavail * n.f_bsize;
        rl_log(@"[CLEAN] after %d min: %.2f GB free, %+.2f GB since the start", m.intValue, now / 1e9, (now - before) / 1e9); });
    return nil;
}

#include <pthread.h>
#include <sys/stat.h>
#define LOG_MAX 4000000
NSString *const AppLogDidChange = @"AppLogDidChange";
static NSMutableString *gLog; static FILE *gLogFile;
static NSString *Docs(void) { return NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject; }
void app_log(const char *line) {
    static dispatch_once_t once; dispatch_once(&once, ^{ gLog = [NSMutableString string]; });
    static pthread_mutex_t fl = PTHREAD_MUTEX_INITIALIZER; pthread_mutex_lock(&fl);
    if (gLogFile && ftell(gLogFile) > LOG_MAX) { fclose(gLogFile); gLogFile = NULL; }
    if (!gLogFile) {        // a log that has grown too large becomes jinsb_log_old.txt, in place of the one before it
        NSString *f = [Docs() stringByAppendingPathComponent:@"jinsb_log.txt"]; struct stat st;
        if (!stat(f.fileSystemRepresentation, &st) && st.st_size > LOG_MAX) rename(f.fileSystemRepresentation, [Docs() stringByAppendingPathComponent:@"jinsb_log_old.txt"].fileSystemRepresentation);
        gLogFile = fopen(f.fileSystemRepresentation, "a"); if (gLogFile) fseek(gLogFile, 0, SEEK_END); }
    // lines of the injection are forced to disk: after a kernel panic they are the only record of how far it got
    if (gLogFile) {         // the time, once a minute, on a line of its own
        time_t now = time(NULL); static _Atomic long last; long m = now / 60;
        if (atomic_exchange(&last, m) != m) { struct tm tm; localtime_r(&now, &tm); char t[48]; strftime(t, sizeof t, "[TIME] %Y-%m-%d %H:%M", &tm); fprintf(gLogFile, "%s\n", t); } }
    if (gLogFile) { fprintf(gLogFile, "%s\n", line); fflush(gLogFile); if (!strncmp(line, "[INJ]", 5) || !strncmp(line, "[HOOK]", 6) || !strncmp(line, "[K]", 3) || !strncmp(line, "===", 3)) fcntl(fileno(gLogFile), F_FULLFSYNC); }
    pthread_mutex_unlock(&fl);
    NSLog(@"[jinsb] %s", line);
    NSString *s = [NSString stringWithUTF8String:line] ?: @"(non-utf8 line)";
    @synchronized (gLog) { [gLog appendFormat:@"%@\n", s]; if (gLog.length > 1500000) [gLog deleteCharactersInRange:NSMakeRange(0, 500000)]; }
    dispatch_async(dispatch_get_main_queue(), ^{ [NSNotificationCenter.defaultCenter postNotificationName:AppLogDidChange object:nil]; });
}
NSString *app_log_text(void) { if (!gLog) return @""; @synchronized (gLog) { return [gLog copy]; } }

@implementation ViewController
@end

// ---------------- small views of the main page ----------------
@interface VanStatCard : UIView
@property (nonatomic, strong) UILabel *titleLabel, *valueLabel;
@end
@implementation VanStatCard
- (instancetype)initWithTitle:(NSString *)title {
    if ((self = [super init])) {
        self.backgroundColor = [UIColor colorWithRed:0.035 green:0.06 blue:0.07 alpha:1.0];
        self.layer.cornerRadius = 9; self.layer.borderWidth = 1;
        self.layer.borderColor = [UIColor colorWithRed:0.0 green:0.9 blue:1.0 alpha:0.22].CGColor;
        _titleLabel = [UILabel new]; _titleLabel.text = title;
        _titleLabel.font = [UIFont monospacedSystemFontOfSize:9 weight:UIFontWeightMedium];
        _titleLabel.textColor = [UIColor colorWithWhite:0.55 alpha:1.0];
        _valueLabel = [UILabel new]; _valueLabel.text = @"—";
        _valueLabel.font = [UIFont monospacedSystemFontOfSize:14 weight:UIFontWeightHeavy];
        _valueLabel.textColor = [UIColor colorWithRed:0.0 green:1.0 blue:0.5 alpha:1.0];
        _valueLabel.adjustsFontSizeToFitWidth = YES; _valueLabel.minimumScaleFactor = 0.6;
        [self addSubview:_titleLabel]; [self addSubview:_valueLabel];
    }
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width, h = self.bounds.size.height;
    self.titleLabel.frame = CGRectMake(9, 5, w - 18, 12);
    self.valueLabel.frame = CGRectMake(9, 18, w - 14, h - 22);
}
- (void)setValue:(NSString *)v color:(UIColor *)c { self.valueLabel.text = v; self.valueLabel.textColor = c; }
@end

@interface MainViewController ()
@property (nonatomic, strong) UILabel *bigTitle;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UILabel *consoleTitle;
@property (nonatomic, strong) UIButton *exportButton;
@property (nonatomic, strong) UITextView *consoleView;
@property (nonatomic, strong) UIButton *closeButton;
@property (nonatomic, strong) UIButton *injectButton;
@property (nonatomic, strong) NSArray<VanStatCard *> *cards;
@property (nonatomic, strong) UIScrollView *pillsScroll;
@property (nonatomic, strong) NSArray<UIButton *> *pills;
@property (nonatomic, strong) NSArray<NSString *> *pillKeys;
@property (nonatomic, strong) UIButton *selfCheckButton;
@property (nonatomic, strong) UIButton *reconnectButton;
@property (nonatomic, strong) UIButton *cleanButton;
@property (nonatomic, strong) NSTimer *uiTimer;
@property (nonatomic, strong) NSDictionary *lastPreview;
@end

@implementation MainViewController {
    BOOL _busy, _selfTesting;
}

- (UIColor *)neon { return [UIColor colorWithRed:0.0 green:1.0 blue:0.5 alpha:1.0]; }        // #00FF7F
- (UIColor *)cyan { return [UIColor colorWithRed:0.0 green:0.9 blue:1.0 alpha:1.0]; }        // #00E5FF
- (UIColor *)bg   { return [UIColor colorWithRed:0.02 green:0.03 blue:0.04 alpha:1.0]; }      // near black
- (UIFont *)mono:(CGFloat)size weight:(UIFontWeight)w { return [UIFont monospacedSystemFontOfSize:size weight:w]; }

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Van内核";
    self.view.backgroundColor = [self bg];
    [self buildUI];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(refresh) name:AppLogDidChange object:nil];
    UIApplication.sharedApplication.idleTimerDisabled = YES;
    // A suspended app cannot answer hooks and SpringBoard's main thread would hang in the next hooked call: without a
    // keep-alive assertion the hooks leave when the app goes to the background and come back with it.
    [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationDidEnterBackgroundNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *n) {
        if (g_rl_ready && !g_rl_keepalive && !g_inj_local) { app_log("[HOOK] going to the background without keep-alive: hooks removed until the app is opened again"); rl_hooks_remove_all(); } }];
    [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationWillEnterForegroundNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *n) {
        if (g_rl_ready && !g_rl_keepalive && !g_inj_local) dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{ rl_hooks_install_pending(); }); }];
    NSArray *args = NSProcessInfo.processInfo.arguments;
    { extern const void *_dyld_get_shared_cache_range(size_t *length); size_t len = 0; const void *b = _dyld_get_shared_cache_range(&len);
      rl_log(@"[INJ] jinsb %@, this app's shared cache: 0x%llx (slide 0x%llx, %zu MB)", [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"], (uint64_t)b, (uint64_t)b - 0x180000000ull, len >> 20); }
    { extern int g_local_handoff; g_local_handoff = [args containsObject:@"handoff"]; }
    { extern int g_pump_loop; g_pump_loop = [args containsObject:@"pumploop"]; }
    if ([args containsObject:@"local"]) dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{      // loopback: everything inside this app
        if (!inject_local() && !rl_start()) { rl_selftest(); app_log("=== ready ===");
            if ([args containsObject:@"cmd"]) { extern void rl_cmd_loop(void); rl_cmd_loop(); }
        } else app_log("=== done ==="); });
    if ([args containsObject:@"inject"]) dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{ [self inject]; });
    if ([args containsObject:@"ktest"]) dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{ kernel_selftest(); app_log("=== done ==="); });
    if ([args containsObject:@"respring"]) dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{ [self respring]; });
    __weak typeof(self) me = self;
    self.uiTimer = [NSTimer scheduledTimerWithTimeInterval:0.5 repeats:YES block:^(NSTimer *t) { [me refreshStats]; [me refreshPills]; }];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.navigationController setNavigationBarHidden:YES animated:NO];
    [self refresh]; [self refreshStats]; [self refreshPills];
}

- (void)buildUI {
    UIColor *neon = [self neon], *cyan = [self cyan];

    self.bigTitle = [UILabel new];
    self.bigTitle.text = @"VAN KERNEL";
    self.bigTitle.textColor = neon;
    self.bigTitle.font = [self mono:27 weight:UIFontWeightHeavy];
    self.bigTitle.layer.shadowColor = neon.CGColor;
    self.bigTitle.layer.shadowRadius = 8;
    self.bigTitle.layer.shadowOpacity = 0.75;
    self.bigTitle.layer.shadowOffset = CGSizeZero;
    [self.view addSubview:self.bigTitle];

    self.statusLabel = [UILabel new];
    self.statusLabel.textColor = cyan;
    self.statusLabel.font = [self mono:11 weight:UIFontWeightMedium];
    self.statusLabel.text = @"内核 —   已注入 —   框 0";
    [self.view addSubview:self.statusLabel];

    // 状态卡片：内核 / 注入 / 游戏 PID / 附加 / 目标 / 帧率
    NSArray<NSString *> *titles = @[@"内核", @"注入", @"游戏 PID", @"附加", @"人数 / 框", @"帧率"];
    NSMutableArray<VanStatCard *> *cards = [NSMutableArray array];
    for (NSString *t in titles) { VanStatCard *c = [[VanStatCard alloc] initWithTitle:t]; [self.view addSubview:c]; [cards addObject:c]; }
    self.cards = cards;

    // 快捷开关
    self.pillKeys = @[@"box", @"name", @"hp", @"dist", @"line", @"alert", @"team"];
    NSArray<NSString *> *pillNames = @[@"方框", @"名字", @"血条", @"距离", @"射线", @"预警", @"队色"];
    self.pillsScroll = [[UIScrollView alloc] init];
    self.pillsScroll.showsHorizontalScrollIndicator = NO;
    self.pillsScroll.alwaysBounceHorizontal = YES;
    [self.view addSubview:self.pillsScroll];
    NSMutableArray<UIButton *> *pills = [NSMutableArray array];
    for (NSUInteger i = 0; i < self.pillKeys.count; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
        [b setTitle:pillNames[i] forState:UIControlStateNormal];
        b.titleLabel.font = [self mono:12 weight:UIFontWeightBold];
        b.layer.cornerRadius = 15; b.layer.borderWidth = 1;
        NSString *key = self.pillKeys[i];
        [b addAction:[UIAction actionWithHandler:^(UIAction *a) {
            BOOL now = [prefs_get(@"VkEsp", key) boolValue];
            prefs_set(@"VkEsp", key, @(!now));
            [self refreshPills];
        }] forControlEvents:UIControlEventTouchUpInside];
        [self.pillsScroll addSubview:b]; [pills addObject:b];
    }
    self.pills = pills;

    self.selfCheckButton = [UIButton buttonWithType:UIButtonTypeCustom];
    [self.selfCheckButton setTitle:@"自检" forState:UIControlStateNormal];
    [self.selfCheckButton setTitleColor:cyan forState:UIControlStateNormal];
    self.selfCheckButton.titleLabel.font = [self mono:12 weight:UIFontWeightBold];
    self.selfCheckButton.layer.cornerRadius = 8; self.selfCheckButton.layer.borderWidth = 1;
    self.selfCheckButton.layer.borderColor = [cyan colorWithAlphaComponent:0.5].CGColor;
    self.selfCheckButton.backgroundColor = [UIColor colorWithRed:0.02 green:0.08 blue:0.10 alpha:1.0];
    [self.selfCheckButton addTarget:self action:@selector(selfCheck:) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.selfCheckButton];

    self.reconnectButton = [UIButton buttonWithType:UIButtonTypeCustom];
    [self.reconnectButton setTitle:@"重连" forState:UIControlStateNormal];
    [self.reconnectButton setTitleColor:[UIColor colorWithRed:1.0 green:0.72 blue:0.15 alpha:1.0] forState:UIControlStateNormal];
    self.reconnectButton.titleLabel.font = [self mono:12 weight:UIFontWeightBold];
    self.reconnectButton.layer.cornerRadius = 8; self.reconnectButton.layer.borderWidth = 1;
    self.reconnectButton.layer.borderColor = [[UIColor colorWithRed:1.0 green:0.72 blue:0.15 alpha:1.0] colorWithAlphaComponent:0.5].CGColor;
    self.reconnectButton.backgroundColor = [UIColor colorWithRed:0.10 green:0.07 blue:0.02 alpha:1.0];
    [self.reconnectButton addTarget:self action:@selector(reconnect:) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.reconnectButton];

    self.cleanButton = [UIButton buttonWithType:UIButtonTypeCustom];
    [self.cleanButton setTitle:@"清理" forState:UIControlStateNormal];
    [self.cleanButton setTitleColor:[UIColor colorWithRed:0.72 green:0.60 blue:1.0 alpha:1.0] forState:UIControlStateNormal];
    self.cleanButton.titleLabel.font = [self mono:12 weight:UIFontWeightBold];
    self.cleanButton.layer.cornerRadius = 8; self.cleanButton.layer.borderWidth = 1;
    self.cleanButton.layer.borderColor = [[UIColor colorWithRed:0.72 green:0.60 blue:1.0 alpha:1.0] colorWithAlphaComponent:0.5].CGColor;
    self.cleanButton.backgroundColor = [UIColor colorWithRed:0.06 green:0.04 blue:0.10 alpha:1.0];
    [self.cleanButton addTarget:self action:@selector(cleanOldModels:) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.cleanButton];

    self.consoleTitle = [UILabel new];
    self.consoleTitle.text = @"▍控制台";
    self.consoleTitle.textColor = cyan;
    self.consoleTitle.font = [self mono:11 weight:UIFontWeightBold];
    [self.view addSubview:self.consoleTitle];

    self.exportButton = [UIButton buttonWithType:UIButtonTypeCustom];
    [self.exportButton setTitle:@"导出 ⤴" forState:UIControlStateNormal];
    [self.exportButton setTitleColor:cyan forState:UIControlStateNormal];
    self.exportButton.titleLabel.font = [self mono:11 weight:UIFontWeightBold];
    self.exportButton.layer.cornerRadius = 6;
    self.exportButton.layer.borderWidth = 1;
    self.exportButton.layer.borderColor = [cyan colorWithAlphaComponent:0.5].CGColor;
    self.exportButton.backgroundColor = [UIColor colorWithRed:0.02 green:0.08 blue:0.10 alpha:1.0];
    [self.exportButton addTarget:self action:@selector(shareLog:) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.exportButton];

    self.consoleView = [[UITextView alloc] init];
    self.consoleView.editable = NO;
    self.consoleView.selectable = YES;
    self.consoleView.backgroundColor = [UIColor colorWithRed:0.0 green:0.02 blue:0.015 alpha:1.0];
    self.consoleView.textColor = [UIColor colorWithRed:0.25 green:1.0 blue:0.55 alpha:1.0];
    self.consoleView.font = [self mono:9.5 weight:UIFontWeightRegular];
    self.consoleView.layer.cornerRadius = 8;
    self.consoleView.layer.borderWidth = 1;
    self.consoleView.layer.borderColor = [neon colorWithAlphaComponent:0.3].CGColor;
    self.consoleView.textContainerInset = UIEdgeInsetsMake(6, 6, 6, 6);
    [self.view addSubview:self.consoleView];

    self.closeButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.closeButton.backgroundColor = [UIColor colorWithRed:0.06 green:0.09 blue:0.10 alpha:1.0];
    self.closeButton.layer.cornerRadius = 10;
    self.closeButton.layer.borderWidth = 1;
    self.closeButton.layer.borderColor = [UIColor colorWithWhite:0.42 alpha:1.0].CGColor;
    [self.closeButton setTitle:@"关闭" forState:UIControlStateNormal];
    [self.closeButton setTitleColor:[UIColor colorWithWhite:0.85 alpha:1.0] forState:UIControlStateNormal];
    self.closeButton.titleLabel.font = [self mono:16 weight:UIFontWeightBold];
    [self.closeButton addTarget:self action:@selector(closeApp) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.closeButton];

    self.injectButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.injectButton.backgroundColor = neon;
    self.injectButton.layer.cornerRadius = 10;
    self.injectButton.layer.borderWidth = 1.5;
    self.injectButton.layer.borderColor = [UIColor colorWithRed:0.85 green:1.0 blue:0.92 alpha:1.0].CGColor;
    self.injectButton.layer.shadowColor = neon.CGColor;
    self.injectButton.layer.shadowRadius = 12;
    self.injectButton.layer.shadowOpacity = 0.85;
    self.injectButton.layer.shadowOffset = CGSizeZero;
    [self.injectButton setTitle:@"注入" forState:UIControlStateNormal];
    [self.injectButton setTitleColor:[UIColor colorWithRed:0.01 green:0.05 blue:0.03 alpha:1.0] forState:UIControlStateNormal];
    self.injectButton.titleLabel.font = [self mono:19 weight:UIFontWeightHeavy];
    [self.injectButton addTarget:self action:@selector(inject) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.injectButton];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat W = self.view.bounds.size.width, H = self.view.bounds.size.height;
    CGFloat safeTop = self.view.safeAreaInsets.top, safeBot = self.view.safeAreaInsets.bottom;
    CGFloat pad = 14, top = safeTop + 4;
    self.bigTitle.frame = CGRectMake(pad, top, W - 2 * pad, 34);
    self.statusLabel.frame = CGRectMake(pad + 1, top + 36, W - 2 * pad, 16);
    CGFloat y = top + 56, gap = 8, cardH = 44;
    CGFloat cardW = (W - 2 * pad - 2 * gap) / 3.0;
    for (NSUInteger i = 0; i < self.cards.count; i++) {
        NSUInteger r = i / 3, c = i % 3;
        self.cards[i].frame = CGRectMake(pad + (CGFloat)c * (cardW + gap), y + (CGFloat)r * (cardH + gap), cardW, cardH);
    }
    y += cardH * 2 + gap + 8;
    self.pillsScroll.frame = CGRectMake(pad, y, W - 2 * pad, 30);
    CGFloat px = 0, pillW = 60;
    for (UIButton *b in self.pills) { b.frame = CGRectMake(px, 0, pillW, 30); px += pillW + 7; }
    self.pillsScroll.contentSize = CGSizeMake(MAX(px, W - 2 * pad), 30);
    y += 30 + 8;
    self.selfCheckButton.frame = CGRectMake(pad, y, 78, 32);
    self.reconnectButton.frame = CGRectMake(pad + 86, y, 78, 32);
    self.cleanButton.frame = CGRectMake(pad + 172, y, 78, 32);
    y += 32 + 8;
    self.consoleTitle.frame = CGRectMake(pad + 1, y, 140, 16);
    self.exportButton.frame = CGRectMake(W - pad - 68, y - 4, 68, 24);
    CGFloat conY = y + 22;
    CGFloat btnH = 54, btnY = H - safeBot - 8 - btnH, btnGap = 10;
    CGFloat closeW = (W - 2 * pad - btnGap) * 0.36;
    self.closeButton.frame = CGRectMake(pad, btnY, closeW, btnH);
    self.injectButton.frame = CGRectMake(pad + closeW + btnGap, btnY, W - 2 * pad - closeW - btnGap, btnH);
    self.consoleView.frame = CGRectMake(pad, conY, W - 2 * pad, MAX(60, btnY - 10 - conY));
}

- (void)refresh {
    NSString *t = app_log_text(); if (t.length > 60000) t = [t substringFromIndex:t.length - 60000];
    self.consoleView.text = t; [self.consoleView scrollRangeToVisible:NSMakeRange(self.consoleView.text.length, 0)];
    int boxes = 0; NSRange r = [t rangeOfString:@"box=" options:NSBackwardsSearch];
    if (r.location != NSNotFound) { NSScanner *sc = [NSScanner scannerWithString:[t substringFromIndex:r.location + 4]]; [sc scanInt:&boxes]; }
    self.statusLabel.text = [NSString stringWithFormat:@"内核 %@   已注入 %@   框 %d", gKernelOK ? @"✅" : @"—", g_rl_ready ? @"✅" : @"—", boxes];
}

- (void)refreshStats {
    NSString *j = van_preview_get();
    NSDictionary *d = j.length ? [NSJSONSerialization JSONObjectWithData:[j dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil] : nil;
    if (![d isKindOfClass:NSDictionary.class]) d = nil;
    self.lastPreview = d;
    UIColor *neon = [self neon], *cyan = [self cyan], *amber = [UIColor colorWithRed:1.0 green:0.72 blue:0.15 alpha:1.0], *dim = [UIColor colorWithWhite:0.45 alpha:1.0];
    int boxes = d ? [d[@"n"] intValue] : 0, chars = d ? [d[@"chars"] intValue] : 0, fps = d ? [d[@"fps"] intValue] : 0;
    int pid = d ? [d[@"pid"] intValue] : 0, att = d ? [d[@"att"] intValue] : 0, err = d ? [d[@"err"] intValue] : 0;
    [self.cards[0] setValue:(gKernelOK ? @"✅ 就绪" : @"—") color:(gKernelOK ? neon : dim)];
    [self.cards[1] setValue:(g_rl_ready ? @"✅ 已注入" : @"—") color:(g_rl_ready ? neon : dim)];
    [self.cards[2] setValue:(pid > 0 ? [NSString stringWithFormat:@"%d", pid] : @"未找到") color:(pid > 0 ? cyan : dim)];
    [self.cards[3] setValue:(att ? @"已附加" : @"—") color:(att ? neon : dim)];
    [self.cards[4] setValue:(d ? [NSString stringWithFormat:@"%d / %d", chars, boxes] : @"—") color:(d ? cyan : dim)];
    [self.cards[5] setValue:(fps > 0 ? [NSString stringWithFormat:@"%d FPS", fps] : @"—") color:(fps > 0 ? amber : dim)];
    self.cards[1].accessibilityHint = err > 0 ? [NSString stringWithFormat:@"err %d", err] : nil;
}

- (void)refreshPills {
    UIColor *neon = [self neon];
    for (NSUInteger i = 0; i < self.pills.count; i++) {
        UIButton *b = self.pills[i];
        BOOL on = [prefs_get(@"VkEsp", self.pillKeys[i]) boolValue];
        b.backgroundColor = on ? neon : [UIColor colorWithRed:0.05 green:0.08 blue:0.09 alpha:1.0];
        [b setTitleColor:(on ? [UIColor colorWithRed:0.01 green:0.05 blue:0.03 alpha:1.0] : [neon colorWithAlphaComponent:0.7]) forState:UIControlStateNormal];
        b.layer.borderColor = [neon colorWithAlphaComponent:(on ? 0.9 : 0.32)].CGColor;
    }
}

- (NSString *)statusText {
    NSDictionary *d = self.lastPreview;
    int boxes = d ? [d[@"n"] intValue] : 0, chars = d ? [d[@"chars"] intValue] : 0, fps = d ? [d[@"fps"] intValue] : 0;
    int pid = d ? [d[@"pid"] intValue] : 0, att = d ? [d[@"att"] intValue] : 0, err = d ? [d[@"err"] intValue] : 0;
    BOOL vk = rl_tweak_on(@"VkEsp");
    return [NSString stringWithFormat:@"内核会话：%@ ｜ 注入：%@ ｜ VkEsp：%@\n游戏 PID：%@ ｜ 附加：%@\n目标：%d 人 / %d 框 ｜ 帧率：%@ ｜ 读错：%d",
        gKernelOK ? @"✅" : @"—", g_rl_ready ? @"✅" : @"—", vk ? @"开" : @"关",
        pid > 0 ? [NSString stringWithFormat:@"%d", pid] : @"未找到", att ? @"已附加" : @"未附加",
        chars, boxes, fps > 0 ? [NSString stringWithFormat:@"%d FPS", fps] : @"—", err];
}
- (void)showAlert:(NSString *)title msg:(NSString *)msg {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:title message:msg preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)selfCheck:(UIButton *)sender {
    if (g_rl_ready) {
        // 已注入：内核会话由 VkEsp 线程持有，不能另开一个；让插件在它自己的会话里跑 4 项自检
        prefs_set(@"VkEsp", @"selftestAt", @([[NSDate date] timeIntervalSince1970]));
        rl_log(@"[SELFCHECK] requested in-plugin kernel selftest");
        __weak typeof(self) me = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            NSString *kt = van_kernel_selftest_last();
            if (!kt.length) kt = @"（插件还没返回结果，稍后再点一次「自检」）";
            [me showAlert:@"自检（插件内核会话）" msg:[NSString stringWithFormat:@"%@\n——\n%@", kt, [me statusText]]];
        });
        return;
    }
    if (_selfTesting) return; _selfTesting = YES;
    rl_log(@"[SELFCHECK] kernel selftest (own session)…");
    __weak typeof(self) me = self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSString *kt = van_kernel_selftest();
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) s = me; if (!s) return; s->_selfTesting = NO;
            [s showAlert:@"自检（内核会话）" msg:[NSString stringWithFormat:@"%@\n——\n%@", kt, [s statusText]]];
        });
    });
}

- (void)reconnect:(UIButton *)sender {
    prefs_set(@"VkEsp", @"reconnectAt", @([[NSDate date] timeIntervalSince1970]));
    rl_log(@"[Van] reconnect requested (pid/base reset on next read)");
    [self showAlert:@"重连" msg:@"已请求重新找游戏进程 / 重新附加 / 重新取 base。"];
}

- (void)cleanOldModels:(UIButton *)sender {
    if (!g_rl_ready) { [self showAlert:@"清理" msg:@"先点「注入」：清理要在 SpringBoard 里启动。"]; return; }
    rl_log(@"[Van] asking iOS to clean old ANE model copies…");
    __weak typeof(self) me = self;
    dispatch_async(rl_tweak_queue(), ^{
        NSString *why = clean_old_models();
        if (why) dispatch_async(dispatch_get_main_queue(), ^{ [me showAlert:@"清理" msg:why]; });
    });
}

// (the respring can take the app down before the system has written a setting changed a moment ago)
- (void)respring { CFPreferencesAppSynchronize(kCFPreferencesCurrentApplication); respring_present(self); }
// The log file holds the earlier runs too: after a freeze or a restart it is the only record of the run that failed.
- (void)shareLog:(UIButton *)sender {
    NSURL *file = [NSURL fileURLWithPath:[Docs() stringByAppendingPathComponent:@"jinsb_log.txt"]];
    UIActivityViewController *share = [[UIActivityViewController alloc] initWithActivityItems:@[file] applicationActivities:nil];
    share.popoverPresentationController.sourceView = sender;
    share.popoverPresentationController.sourceRect = sender.bounds;
    [self presentViewController:share animated:YES completion:nil];
}
- (void)closeApp {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"关闭 Van" message:@"退出后注入的 hook 随 App 结束而移除。" preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"关闭" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x) { exit(0); }]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)inject {
    // A second injection into a SpringBoard whose main thread already waits on this app's hooks borrows that very
    // thread again and stops it for good: the phone freezes. Once per run of the app is all it takes.
    if (g_rl_ready) {
        UIAlertController *a = [UIAlertController alertControllerWithTitle:@"已注入" message:@"插件正在运行。要换插件请关闭本 App 再打开，重新点注入。" preferredStyle:UIAlertControllerStyleAlert];
        [a addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleCancel handler:nil]]; [self presentViewController:a animated:YES completion:nil]; return;
    }
    if (_busy) return; _busy = YES;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        int krc = kernel_run(inject_hook);
        gKernelOK = (krc == 0);
        { extern int g_inj_armed, inject_target_phase2(void); if (g_inj_armed) inject_target_phase2(); }       // target mode (an ordinary app), see Inject.m
        // hooks go in only after the kernel session has been closed
        NSArray *args = NSProcessInfo.processInfo.arguments;
        if (g_inj_ready && !rl_start()) {
            rl_keepalive(); if ([args containsObject:@"selftest"]) rl_selftest(); app_log("=== ready ===");
            rl_log(@"%@", @"Keep this app open in the background: closing it or a respring removes the tweaks.");
            if ([args containsObject:@"home"]) dispatch_async(dispatch_get_main_queue(), ^{ [UIApplication.sharedApplication performSelector:NSSelectorFromString(@"suspend")]; });
            if ([args containsObject:@"cmd"]) { extern void rl_cmd_loop(void); static dispatch_once_t once; dispatch_once(&once, ^{ dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{ rl_cmd_loop(); }); }); }
        } else app_log("=== done ===");
        dispatch_async(dispatch_get_main_queue(), ^{ self->_busy = NO; [self refresh]; [self refreshStats]; });
    });
}
@end
