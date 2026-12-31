// vk_root.m — Van v3 最简 UI（替换 Cyanide 根控制器）
#import <UIKit/UIKit.h>

extern bool vk_esp_apply_in_session(void);
extern int kernel_session_start(void);
extern bool kernel_session_shutdown(void);
extern bool kernel_session_ready(void);
extern bool kernel_session_active(void);
extern int remote_call_last_init_failure(void);
extern unsigned int remote_call_last_init_failure_pid(void);
extern const char *remote_call_init_failure_description(int failure);
extern bool remote_call_init_wedged(void);
extern bool terminus_backend_target_supported(void);
extern bool vk_esp_stop_in_session(void);
// Cyanide TaskRop API（RemoteCall）
extern int init_remote_call(const char *name, bool verbose);
extern void remote_call_set_live_main_loop_pump(bool enabled, unsigned sliceMs);

@interface VKRootViewController : UIViewController
@property (nonatomic, strong) UILabel *status;
@property (nonatomic, strong) UITextView *logView;
@property (nonatomic, strong) NSMutableString *logText;
@end

@implementation VKRootViewController
- (void)vlog:(NSString *)s {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.logText appendFormat:@"%@\n", s];
        if (self.logText.length > 60000) [self.logText deleteCharactersInRange:NSMakeRange(0, self.logText.length - 60000)];
        self.logView.text = self.logText;
        [self.logView scrollRangeToVisible:NSMakeRange(self.logView.text.length, 0)];
    });
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.blackColor;
    self.logText = [NSMutableString string];
    self.status = [[UILabel alloc] initWithFrame:CGRectMake(12, 60, self.view.bounds.size.width - 24, 24)];
    self.status.textColor = UIColor.whiteColor; self.status.font = [UIFont systemFontOfSize:12];
    self.status.text = [NSString stringWithFormat:@"%@ / %@ · 自检 -- · 未注入 · 框 0",
                        [[UIDevice currentDevice] model], [[UIDevice currentDevice] systemVersion]];
    [self.view addSubview:self.status];

    UIButton *inj = [UIButton buttonWithType:UIButtonTypeSystem];
    inj.frame = CGRectMake(12, 96, self.view.bounds.size.width - 24, 56);
    [inj setTitle:@"注入" forState:UIControlStateNormal];
    inj.titleLabel.font = [UIFont boldSystemFontOfSize:22];
    inj.backgroundColor = UIColor.systemGreenColor;
    inj.layer.cornerRadius = 10;
    [inj addTarget:self action:@selector(onInject) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:inj];

    self.logView = [[UITextView alloc] initWithFrame:CGRectMake(12, 164, self.view.bounds.size.width - 24, self.view.bounds.size.height - 260)];
    self.logView.backgroundColor = [UIColor colorWithWhite:0.1 alpha:1];
    self.logView.textColor = UIColor.greenColor; self.logView.font = [UIFont fontWithName:@"Menlo" size:10];
    self.logView.editable = NO;
    [self.view addSubview:self.logView];

    UIButton *cp = [UIButton buttonWithType:UIButtonTypeSystem];
    cp.frame = CGRectMake(12, self.view.bounds.size.height - 88, 140, 40); [cp setTitle:@"复制日志" forState:0];
    [cp addTarget:self action:@selector(onCopy) forControlEvents:UIControlEventTouchUpInside]; [self.view addSubview:cp];
    UIButton *ex = [UIButton buttonWithType:UIButtonTypeSystem];
    ex.frame = CGRectMake(160, self.view.bounds.size.height - 88, 140, 40); [ex setTitle:@"安全退出" forState:0];
    [ex addTarget:self action:@selector(onExit) forControlEvents:UIControlEventTouchUpInside]; [self.view addSubview:ex];
    [self vlog:@"[ov] Van v3 最简 UI 就绪"];
}
- (void)onInject {
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        [self vlog:@"[ov] 注入 1/4：kernel_session_start（Terminus → KRW）…"];
        int krc = kernel_session_start();
        [self vlog:[NSString stringWithFormat:@"[ov] kernel_session_start rc=%d", krc]];
        if (krc != 0) {
            [self vlog:@"[ov] KRW 未就绪 → 停（不往下走）"];
            dispatch_async(dispatch_get_main_queue(), ^{ self.status.text = [NSString stringWithFormat:@"KRW 失败 rc=%d", krc]; });
            return;
        }
        [self vlog:@"[ov] 注入 2/4：init_remote_call(SpringBoard)…"];
        int rc = init_remote_call("SpringBoard", false);
        [self vlog:[NSString stringWithFormat:@"[ov] init_remote_call rc=%d", rc]];
        if (rc != 0) {
            int f = remote_call_last_init_failure();
            [self vlog:[NSString stringWithFormat:@"[ov] init fail=%d desc=%s pid=%u",
                        f, remote_call_init_failure_description(f) ?: "?", remote_call_last_init_failure_pid()]];
            [self vlog:[NSString stringWithFormat:@"[ov] kernel_session_ready=%d active=%d target_supported=%d wedged=%d",
                        kernel_session_ready() ? 1 : 0, kernel_session_active() ? 1 : 0,
                        terminus_backend_target_supported() ? 1 : 0, remote_call_init_wedged() ? 1 : 0]];
            [self vlog:@"[ov] RemoteCall 会话失败 → 停"];
            dispatch_async(dispatch_get_main_queue(), ^{ self.status.text = [NSString stringWithFormat:@"RemoteCall 失败 rc=%d", rc]; });
            return;
        }
        [self vlog:@"[ov] 注入 3/4：live main loop pump 25ms…"];
        remote_call_set_live_main_loop_pump(true, 25);
        [self vlog:@"[ov] 注入 4/4：vk_esp_apply_in_session…"];
        bool ok = vk_esp_apply_in_session();
        [self vlog:[NSString stringWithFormat:@"[ov] vk_esp_apply_in_session=%d", ok ? 1 : 0]];
        dispatch_async(dispatch_get_main_queue(), ^{ self.status.text = ok ? @"已注入 · 看屏幕" : @"方块失败（看日志）"; });
    });
}
- (void)onCopy {
    UIPasteboard.generalPasteboard.string = self.logText;
    [self vlog:@"[ov] 日志已复制"];
}
- (void)onExit {
    vk_esp_stop_in_session();
    remote_call_set_live_main_loop_pump(false, 0);
    kernel_session_shutdown();
    [self vlog:@"[ov] 安全退出（隐藏窗口 + pump off + session shutdown）"];
}
@end

__attribute__((constructor)) static void vk_v3_boot(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        UIWindow *w = nil;
        for (UIWindow *win in UIApplication.sharedApplication.windows) { if (win.isKeyWindow) { w = win; break; } }
        if (!w) w = UIApplication.sharedApplication.windows.firstObject;
        if (w) { w.rootViewController = [VKRootViewController new]; [w makeKeyAndVisible]; }
    });
}
