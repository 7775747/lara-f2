//  ViewController.m - Van: the "Van内核" tab. Dark console-style UI (black + neon green/cyan).
//  Launch arguments for unattended runs: "inject", "ktest" (kernel read/write self test), "respring".
#include <stdatomic.h>
#import "ViewController.h"
#import "Prefs.h"

#import "Kernel.h"
extern int inject_bootstrap(void);  // Inject.m
#import "Bridge.h"
#include <fcntl.h>
#include <mach/mach.h>
#include <objc/message.h>
extern int g_inj_local; extern int inject_local(void); extern int g_inj_ready; extern void rl_selftest(void);
static void inject_hook(void) { int r = inject_bootstrap(); app_log(r == 2 ? "[INJ] RESULT: target threads armed" : r ? "[INJ] RESULT: bootstrap failed" : "[INJ] RESULT: SpringBoard call channel ready"); }
static int gKernelOK;   // 1 after kernel_run() returned 0 (kernel read/write ready)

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

@interface MainViewController ()
@property (nonatomic, strong) UILabel *bigTitle;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UIView *panel;
@property (nonatomic, strong) NSArray<UILabel *> *rowLabels;
@property (nonatomic, strong) NSArray<UISwitch *> *rowSwitches;
@property (nonatomic, strong) NSArray<NSString *> *rowKeys;
@property (nonatomic, strong) UILabel *consoleTitle;
@property (nonatomic, strong) UIButton *exportButton;
@property (nonatomic, strong) UITextView *consoleView;
@property (nonatomic, strong) UIButton *closeButton;
@property (nonatomic, strong) UIButton *injectButton;
@end

@implementation MainViewController {
    BOOL _busy;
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
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.navigationController setNavigationBarHidden:YES animated:NO];
    [self reloadSwitches];
    [self refresh];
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

    self.panel = [UIView new];
    self.panel.backgroundColor = [UIColor colorWithRed:0.035 green:0.055 blue:0.065 alpha:1.0];
    self.panel.layer.cornerRadius = 12;
    self.panel.layer.borderWidth = 1;
    self.panel.layer.borderColor = [neon colorWithAlphaComponent:0.35].CGColor;
    [self.view addSubview:self.panel];

    NSArray<NSString *> *titles = @[@"方框", @"名字", @"血条", @"距离", @"射线", @"预警"];
    NSArray<NSString *> *keys = @[@"box", @"name", @"hp", @"dist", @"line", @"alert"];
    self.rowKeys = keys;
    NSMutableArray<UILabel *> *lbs = [NSMutableArray array];
    NSMutableArray<UISwitch *> *sws = [NSMutableArray array];
    for (NSUInteger i = 0; i < titles.count; i++) {
        UILabel *l = [UILabel new];
        l.text = titles[i];
        l.textColor = [UIColor colorWithWhite:0.92 alpha:1.0];
        l.font = [self mono:14 weight:UIFontWeightMedium];
        l.tag = 100 + (NSInteger)i;
        [self.panel addSubview:l];
        [lbs addObject:l];
        UISwitch *s = [UISwitch new];
        s.onTintColor = neon;
        s.tag = 100 + (NSInteger)i;
        s.on = [prefs_get(@"VkEsp", keys[i]) boolValue];
        [s addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
        [self.panel addSubview:s];
        [sws addObject:s];
    }
    self.rowLabels = lbs;
    self.rowSwitches = sws;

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
    CGFloat panelY = top + 60, rowH = 40, panelH = 6 * rowH + 6;
    self.panel.frame = CGRectMake(pad, panelY, W - 2 * pad, panelH);
    for (NSUInteger i = 0; i < self.rowLabels.count; i++) {
        CGFloat ry = 3 + (CGFloat)i * rowH;
        self.rowLabels[i].frame = CGRectMake(14, ry, 160, rowH);
        UISwitch *s = self.rowSwitches[i];
        s.center = CGPointMake(self.panel.bounds.size.width - 14 - s.bounds.size.width / 2.0, ry + rowH / 2.0);
    }
    CGFloat conHeadY = panelY + panelH + 10;
    self.consoleTitle.frame = CGRectMake(pad + 1, conHeadY, 140, 16);
    self.exportButton.frame = CGRectMake(W - pad - 68, conHeadY - 4, 68, 24);
    CGFloat btnH = 54, btnY = H - safeBot - 8 - btnH, gap = 10;
    CGFloat closeW = (W - 2 * pad - gap) * 0.36;
    self.closeButton.frame = CGRectMake(pad, btnY, closeW, btnH);
    self.injectButton.frame = CGRectMake(pad + closeW + gap, btnY, W - 2 * pad - closeW - gap, btnH);
    self.consoleView.frame = CGRectMake(pad, conHeadY + 22, W - 2 * pad, MAX(60, btnY - 10 - (conHeadY + 22)));
}

- (void)reloadSwitches {
    for (NSUInteger i = 0; i < self.rowSwitches.count; i++) {
        self.rowSwitches[i].on = [prefs_get(@"VkEsp", self.rowKeys[i]) boolValue];
    }
}

- (void)switchChanged:(UISwitch *)s {
    NSInteger i = s.tag - 100;
    if (i < 0 || i >= (NSInteger)self.rowKeys.count) return;
    prefs_set(@"VkEsp", self.rowKeys[i], @(s.on));
}

- (void)refresh {
    NSString *t = app_log_text(); if (t.length > 60000) t = [t substringFromIndex:t.length - 60000];
    self.consoleView.text = t; [self.consoleView scrollRangeToVisible:NSMakeRange(self.consoleView.text.length, 0)];
    int boxes = 0; NSRange r = [t rangeOfString:@"box=" options:NSBackwardsSearch];
    if (r.location != NSNotFound) { NSScanner *sc = [NSScanner scannerWithString:[t substringFromIndex:r.location + 4]]; [sc scanInt:&boxes]; }
    self.statusLabel.text = [NSString stringWithFormat:@"内核 %@   已注入 %@   框 %d", gKernelOK ? @"✅" : @"—", g_rl_ready ? @"✅" : @"—", boxes];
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
        dispatch_async(dispatch_get_main_queue(), ^{ self->_busy = NO; [self refresh]; });
    });
}
@end
