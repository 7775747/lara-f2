//  PrefsUI.m - Van S4:
//    * 注入插件 tab：内置 VkEsp + 文件导入的插件（JSON / JS），没有在线源。
//    * VkEsp 的「绘图设置」页：紫色圆角卡片风（参考视频），所有选项写进 VkEsp prefs，由 Tweak.x 读取生效。
//    * 其它插件（JS 脚本）用通用设置页（schema 来自插件文件里的 prefs）。
#import "Prefs.h"
#import "Bridge.h"
#import "Sources.h"
#import "Script.h"
#import "AppInject.h"
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

// Van: 内置 tweak 的显示名（内部 key 仍是 VkEsp）
static NSString *tweak_display_name(NSString *n) { return [n isEqualToString:@"VkEsp"] ? @"Van和平精英" : n; }

// ---------------- 绘图设置：颜色与取值 ----------------
static UIColor *vanPurple(void) { return [UIColor colorWithRed:0.66 green:0.55 blue:0.99 alpha:1.0]; }
static UIColor *vanBg(void)     { return [UIColor colorWithRed:0.075 green:0.047 blue:0.135 alpha:1.0]; }
static UIColor *vanCard(void)   { return [UIColor colorWithRed:0.135 green:0.098 blue:0.225 alpha:1.0]; }
static UIColor *vanChip(void)   { return [UIColor colorWithRed:0.18 green:0.14 blue:0.29 alpha:1.0]; }
static UIColor *vanDim(void)    { return [UIColor colorWithRed:0.62 green:0.58 blue:0.72 alpha:1.0]; }

static NSArray<NSString *> *van_options(NSString *key) {
    if ([key isEqualToString:@"shape"]) return @[@"方框", @"四角", @"圆角"];
    if ([key isEqualToString:@"theme"]) return @[@"荧光绿", @"冰蓝", @"电紫", @"琥珀"];
    if ([key isEqualToString:@"frame"]) return @[@"实线", @"霓虹", @"玻璃", @"双线"];
    if ([key isEqualToString:@"hpStyle"]) return @[@"百分比", @"圆环", @"分段"];
    if ([key isEqualToString:@"hpColor"]) return @[@"红", @"绿", @"黄", @"蓝", @"白"];
    if ([key isEqualToString:@"scanFps"]) return @[@"30 帧", @"60 帧", @"120 帧"];
    return @[];
}
static int van_choice(NSString *key) {
    NSArray<NSString *> *o = van_options(key); id v = prefs_get(@"VkEsp", key);
    NSUInteger i = v ? [o indexOfObject:[v description]] : NSNotFound;
    return (i == NSNotFound) ? 0 : (int)i;
}
static UIColor *van_theme_color(int i) {
    switch (i) { case 1: return [UIColor colorWithRed:0.35 green:0.86 blue:1.0 alpha:1.0];
                 case 2: return [UIColor colorWithRed:0.70 green:0.45 blue:1.0 alpha:1.0];
                 case 3: return [UIColor colorWithRed:1.0 green:0.72 blue:0.15 alpha:1.0];
                 default: return [UIColor colorWithRed:0.0 green:1.0 blue:0.5 alpha:1.0]; }
}
static UIColor *van_hp_color(int i) {
    switch (i) { case 0: return [UIColor colorWithRed:1.0 green:0.27 blue:0.27 alpha:1.0];
                 case 2: return [UIColor colorWithRed:1.0 green:0.83 blue:0.15 alpha:1.0];
                 case 3: return [UIColor colorWithRed:0.30 green:0.65 blue:1.0 alpha:1.0];
                 case 4: return [UIColor colorWithRed:0.95 green:0.96 blue:1.0 alpha:1.0];
                 default: return [UIColor colorWithRed:0.20 green:0.95 blue:0.45 alpha:1.0]; }
}
static UIColor *van_text_on(UIColor *c) {
    CGFloat r = 0, g = 0, b = 0, a = 0; [c getRed:&r green:&g blue:&b alpha:&a];
    double lum = 0.2126 * r + 0.7152 * g + 0.0722 * b;
    return lum > 0.55 ? [UIColor colorWithWhite:0.08 alpha:1.0] : [UIColor whiteColor];
}
static NSString *van_fmt(double v, double step, NSString *unit) {
    NSString *s = step >= 1.0 ? [NSString stringWithFormat:@"%.0f", v] : [NSString stringWithFormat:@"%.1f", v];
    return unit.length ? [s stringByAppendingString:unit] : s;
}

// 框形状描边（方框 / 四角 / 圆角），预览和缩略图共用
static void van_stroke_shape(CGContextRef c, CGRect b, int shape, CGFloat lw, UIColor *col) {
    if (b.size.width < 1 || b.size.height < 1) return;
    CGContextSetLineWidth(c, lw); CGContextSetStrokeColorWithColor(c, col.CGColor);
    if (shape == 1) {
        CGFloat len = MIN(b.size.width, b.size.height) * 0.28; if (len < 3) len = 3;
        CGFloat x0 = CGRectGetMinX(b), x1 = CGRectGetMaxX(b), y0 = CGRectGetMinY(b), y1 = CGRectGetMaxY(b);
        CGContextMoveToPoint(c, x0, y0 + len); CGContextAddLineToPoint(c, x0, y0); CGContextAddLineToPoint(c, x0 + len, y0);
        CGContextMoveToPoint(c, x1 - len, y0); CGContextAddLineToPoint(c, x1, y0); CGContextAddLineToPoint(c, x1, y0 + len);
        CGContextMoveToPoint(c, x1, y1 - len); CGContextAddLineToPoint(c, x1, y1); CGContextAddLineToPoint(c, x1 - len, y1);
        CGContextMoveToPoint(c, x0 + len, y1); CGContextAddLineToPoint(c, x0, y1); CGContextAddLineToPoint(c, x0, y1 - len);
        CGContextStrokePath(c);
    } else if (shape == 2) {
        CGFloat rad = MIN(b.size.width, b.size.height) * 0.22; if (rad > 10) rad = 10; if (rad < 2) rad = 2;
        UIBezierPath *p = [UIBezierPath bezierPathWithRoundedRect:b cornerRadius:rad];
        CGContextAddPath(c, p.CGPath); CGContextStrokePath(c);
    } else {
        CGContextStrokeRect(c, b);
    }
}

// ---------------- Van: 小窗口实时预览（按当前绘图设置画） ----------------
@interface VanPreviewView : UIView
@property (nonatomic, copy) NSString *json;
@end
@implementation VanPreviewView
- (instancetype)initWithFrame:(CGRect)f {
    if ((self = [super initWithFrame:f])) {
        self.backgroundColor = [UIColor colorWithRed:0.05 green:0.035 blue:0.10 alpha:1.0];
        self.layer.cornerRadius = 10; self.layer.borderWidth = 1;
        self.layer.borderColor = [vanPurple() colorWithAlphaComponent:0.35].CGColor;
        self.contentMode = UIViewContentModeRedraw;
    }
    return self;
}
- (void)setJson:(NSString *)j { _json = [j copy]; [self setNeedsDisplay]; }
- (void)drawRect:(CGRect)r {
    CGContextRef c = UIGraphicsGetCurrentContext();
    CGContextSetFillColorWithColor(c, [UIColor colorWithRed:0.05 green:0.035 blue:0.10 alpha:1.0].CGColor);
    CGContextFillRect(c, r);
    NSDictionary *d = _json.length ? [NSJSONSerialization JSONObjectWithData:[_json dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil] : nil;
    NSDictionary *at = @{NSFontAttributeName: [UIFont monospacedSystemFontOfSize:9 weight:UIFontWeightMedium],
                         NSForegroundColorAttributeName: [UIColor colorWithWhite:0.6 alpha:1.0]};
    if (![d isKindOfClass:NSDictionary.class]) {
        [@"等待数据..." drawAtPoint:CGPointMake(6, 6) withAttributes:at];
        return;
    }
    double sw = [d[@"w"] doubleValue] ?: 402.0, sh = [d[@"h"] doubleValue] ?: 874.0;
    double aw = r.size.width - 8, ah = r.size.height - 24;
    double s = MIN(aw / sw, ah / sh);
    double ox = (r.size.width - sw * s) / 2.0, oy = 18 + (ah - sh * s) / 2.0;
    CGContextSetLineWidth(c, 1.0); CGContextSetStrokeColorWithColor(c, [UIColor colorWithWhite:1 alpha:0.14].CGColor);
    CGContextStrokeRect(c, CGRectMake(ox, oy, sw * s, sh * s));
    int shape = van_choice(@"shape"), frame = van_choice(@"frame"), hpStyle = van_choice(@"hpStyle");
    int theme = van_choice(@"theme"), hpColor = van_choice(@"hpColor");
    UIColor *tc = van_theme_color(theme), *hc = van_hp_color(hpColor);
    UIColor *teamCol = [UIColor colorWithRed:1.0 green:0.83 blue:0.0 alpha:1.0];
    double opacity = [prefs_get(@"VkEsp", @"opacity") doubleValue] / 100.0; if (opacity < 0.05) opacity = 1.0;
    double hpOp = [prefs_get(@"VkEsp", @"hpOpacity") doubleValue] / 100.0; if (hpOp < 0.05) hpOp = 1.0;
    double boxW = [prefs_get(@"VkEsp", @"boxWidth") doubleValue]; if (boxW < 0.5) boxW = 2.0;
    double hpW = [prefs_get(@"VkEsp", @"hpWidth") doubleValue]; if (hpW < 1.0) hpW = 3.0;
    BOOL stroke = [prefs_get(@"VkEsp", @"stroke") boolValue], team = [prefs_get(@"VkEsp", @"team") boolValue];
    double k = MAX(0.45, s * 2.6);
    for (NSArray *b in d[@"b"]) {
        if (![b isKindOfClass:NSArray.class] || b.count < 6) continue;
        double x = [b[0] doubleValue] * s + ox, y = [b[1] doubleValue] * s + oy;
        double w = MAX(3.0, [b[2] doubleValue] * s), h = MAX(4.0, [b[3] doubleValue] * s);
        BOOL enemy = [b[4] boolValue]; double hp = [b[5] doubleValue];
        UIColor *col = (enemy || !team) ? tc : teamCol;
        CGRect br = CGRectMake(x, y, w, h);
        if (stroke) van_stroke_shape(c, br, shape, (boxW + 3.0) * k, [UIColor colorWithWhite:0 alpha:0.85]);
        if (frame == 1) van_stroke_shape(c, br, shape, boxW * 3.2 * k, [tc colorWithAlphaComponent:opacity * 0.22]);
        if (frame == 2) { CGContextSetFillColorWithColor(c, [tc colorWithAlphaComponent:0.12 * opacity].CGColor); CGContextFillRect(c, br); }
        van_stroke_shape(c, br, shape, MAX(1.0, boxW * k), [col colorWithAlphaComponent:opacity]);
        if (frame == 3) { CGRect bi = CGRectInset(br, MAX(1.5, 1.5 * k), MAX(1.5, 1.5 * k)); if (bi.size.width > 2 && bi.size.height > 2) van_stroke_shape(c, bi, shape, MAX(1.0, boxW * k), [col colorWithAlphaComponent:opacity]); }
        if (hp >= 0) {
            if (hpStyle == 0) {
                NSString *t = [NSString stringWithFormat:@"%.0f%%", hp * 100];
                [t drawAtPoint:CGPointMake(CGRectGetMaxX(br) + 2, y) withAttributes:@{NSFontAttributeName: [UIFont monospacedSystemFontOfSize:7 weight:UIFontWeightBold], NSForegroundColorAttributeName: [hc colorWithAlphaComponent:hpOp]}];
            } else if (hpStyle == 1) {
                CGPoint ctr = CGPointMake(x, y); double rad = MIN(9.0, MAX(4.0, MIN(w, h) * 0.24));
                CGContextSetLineWidth(c, MAX(1.5, hpW * k));
                CGContextSetStrokeColorWithColor(c, [UIColor colorWithWhite:0 alpha:0.55].CGColor);
                CGContextStrokeEllipseInRect(c, CGRectMake(ctr.x - rad, ctr.y - rad, 2 * rad, 2 * rad));
                CGContextSetStrokeColorWithColor(c, [hc colorWithAlphaComponent:hpOp].CGColor);
                CGContextAddArc(c, ctr.x, ctr.y, rad, -M_PI_2, -M_PI_2 + 2 * M_PI * hp, 0); CGContextStrokePath(c);
            } else {
                int segs = 5; double segW = MAX(2.0, hpW * k), gap = 1.5;
                double sh2 = (h - gap * (segs - 1)) / segs; int on = (int)lround(hp * segs);
                for (int k2 = 0; k2 < segs && sh2 >= 1.0; k2++) {
                    CGRect sr = CGRectMake(x - segW - 2.0, y + (segs - 1 - k2) * (sh2 + gap), segW, sh2);
                    CGContextSetFillColorWithColor(c, [UIColor colorWithWhite:0 alpha:0.55].CGColor); CGContextFillRect(c, sr);
                    if (k2 < on) { CGContextSetFillColorWithColor(c, [hc colorWithAlphaComponent:hpOp].CGColor); CGContextFillRect(c, sr); }
                }
            }
        }
    }
    NSString *t = [NSString stringWithFormat:@"人数 %@ · 框 %@", d[@"chars"] ?: @"0", d[@"n"] ?: @"0"];
    [t drawAtPoint:CGPointMake(4, 3) withAttributes:at];
}
@end

// ---------------- 绘图设置：小预览块（框形状 / 血量样式） ----------------
@interface VanThumbView : UIView
@property (nonatomic) int kind;      // 0 框形状，1 血量样式
@property (nonatomic) int index;
@end
@implementation VanThumbView
- (void)drawRect:(CGRect)r {
    CGContextRef c = UIGraphicsGetCurrentContext();
    UIColor *tc = van_theme_color(van_choice(@"theme"));
    UIColor *hc = van_hp_color(van_choice(@"hpColor"));
    if (_kind == 0) {
        CGFloat side = MIN(r.size.width, r.size.height) * 0.72;
        CGRect b = CGRectMake((r.size.width - side) / 2.0, (r.size.height - side) / 2.0, side, side);
        van_stroke_shape(c, b, _index, 1.8, tc);
    } else if (_index == 0) {
        NSDictionary *at = @{NSFontAttributeName: [UIFont monospacedSystemFontOfSize:15 weight:UIFontWeightHeavy], NSForegroundColorAttributeName: [UIColor whiteColor]};
        NSString *t = @"72%"; CGSize sz = [t sizeWithAttributes:at];
        [t drawAtPoint:CGPointMake((r.size.width - sz.width) / 2.0, (r.size.height - sz.height) / 2.0) withAttributes:at];
    } else if (_index == 1) {
        CGPoint ctr = CGPointMake(r.size.width / 2.0, r.size.height / 2.0);
        CGFloat rad = MIN(r.size.width, r.size.height) * 0.36;
        CGContextSetLineWidth(c, 3.0); CGContextSetLineCap(c, kCGLineCapRound);
        CGContextSetStrokeColorWithColor(c, [UIColor colorWithWhite:1 alpha:0.18].CGColor);
        CGContextStrokeEllipseInRect(c, CGRectMake(ctr.x - rad, ctr.y - rad, 2 * rad, 2 * rad));
        CGContextSetStrokeColorWithColor(c, hc.CGColor);
        CGContextAddArc(c, ctr.x, ctr.y, rad, -M_PI_2, -M_PI_2 + 2 * M_PI * 0.72, 0); CGContextStrokePath(c);
        NSDictionary *at = @{NSFontAttributeName: [UIFont monospacedSystemFontOfSize:9 weight:UIFontWeightBold], NSForegroundColorAttributeName: hc};
        NSString *t = @"72"; CGSize sz = [t sizeWithAttributes:at];
        [t drawAtPoint:CGPointMake(ctr.x - sz.width / 2.0, ctr.y - sz.height / 2.0) withAttributes:at];
    } else {
        int segs = 5; CGFloat segW = 6.0, gap = 3.0, hh = 5.0;
        CGFloat total = segs * segW + (segs - 1) * gap;
        CGFloat x0 = (r.size.width - total) / 2.0, y0 = (r.size.height - hh) / 2.0;
        int on = 4;
        for (int i = 0; i < segs; i++) {
            CGRect sr = CGRectMake(x0 + i * (segW + gap), y0, segW, hh);
            CGContextSetFillColorWithColor(c, (i < on ? hc : [UIColor colorWithWhite:1 alpha:0.18]).CGColor);
            CGContextFillRect(c, sr);
        }
    }
}
@end

@interface VanTile : UIControl
@property (nonatomic, strong) VanThumbView *thumb;
@property (nonatomic, strong) UILabel *label;
@property (nonatomic) int kind, index;
@end
@implementation VanTile
- (instancetype)initWithKind:(int)kind index:(int)index title:(NSString *)title {
    if ((self = [super init])) {
        _kind = kind; _index = index;
        self.backgroundColor = vanChip(); self.layer.cornerRadius = 12; self.layer.borderWidth = 0;
        _thumb = [[VanThumbView alloc] init]; _thumb.kind = kind; _thumb.index = index; _thumb.backgroundColor = [UIColor clearColor];
        _thumb.userInteractionEnabled = NO; _thumb.translatesAutoresizingMaskIntoConstraints = NO;
        _label = [UILabel new]; _label.text = title; _label.textAlignment = NSTextAlignmentCenter;
        _label.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium]; _label.textColor = vanDim(); _label.translatesAutoresizingMaskIntoConstraints = NO;
        [self addSubview:_thumb]; [self addSubview:_label];
        [NSLayoutConstraint activateConstraints:@[
            [self.heightAnchor constraintEqualToConstant:88],
            [_thumb.topAnchor constraintEqualToAnchor:self.topAnchor constant:8], [_thumb.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
            [_thumb.widthAnchor constraintEqualToConstant:70], [_thumb.heightAnchor constraintEqualToConstant:50],
            [_label.topAnchor constraintEqualToAnchor:_thumb.bottomAnchor constant:2], [_label.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
            [_label.leadingAnchor constraintGreaterThanOrEqualToAnchor:self.leadingAnchor constant:2], [_label.trailingAnchor constraintLessThanOrEqualToAnchor:self.trailingAnchor constant:-2],
        ]];
    }
    return self;
}
- (void)setSelectedLook:(BOOL)sel {
    self.backgroundColor = sel ? [vanPurple() colorWithAlphaComponent:0.22] : vanChip();
    self.layer.borderWidth = sel ? 1.5 : 0;
    self.layer.borderColor = sel ? vanPurple().CGColor : [UIColor clearColor].CGColor;
    self.label.textColor = sel ? [UIColor whiteColor] : vanDim();
    [self.thumb setNeedsDisplay];
}
@end

// ---------------- 绘图设置卡片 ----------------
@interface VanCard : UIView
@property (nonatomic, strong) UIStackView *stack;
@end
@implementation VanCard
+ (instancetype)cardWithTitle:(NSString *)title {
    VanCard *c = [[VanCard alloc] init];
    c.backgroundColor = vanCard(); c.layer.cornerRadius = 18; c.layer.borderWidth = 1;
    c.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.06].CGColor;
    UIStackView *s = [[UIStackView alloc] init]; s.axis = UILayoutConstraintAxisVertical; s.spacing = 10; s.translatesAutoresizingMaskIntoConstraints = NO;
    [c addSubview:s];
    [NSLayoutConstraint activateConstraints:@[[s.topAnchor constraintEqualToAnchor:c.topAnchor constant:14], [s.bottomAnchor constraintEqualToAnchor:c.bottomAnchor constant:-14],
        [s.leadingAnchor constraintEqualToAnchor:c.leadingAnchor constant:14], [s.trailingAnchor constraintEqualToAnchor:c.trailingAnchor constant:-14]]];
    if (title.length) {
        UILabel *t = [UILabel new]; t.text = title; t.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold]; t.textColor = vanDim();
        [s addArrangedSubview:t];
    }
    c.stack = s;
    return c;
}
@end

@interface VanDrawSettingsController : UIViewController
@end
@implementation VanDrawSettingsController {
    UIScrollView *_scroll;
    UIStackView *_content;
    UIView *_header;
    UIButton *_backButton;
    UILabel *_titleLabel;
    VanPreviewView *_preview;
    UILabel *_previewStats;
    NSMutableArray *_refreshers;
    NSTimer *_timer;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = vanBg();
    _refreshers = [NSMutableArray array];

    _header = [[UIView alloc] init]; _header.backgroundColor = vanBg();
    [self.view addSubview:_header];
    _backButton = [UIButton buttonWithType:UIButtonTypeCustom];
    [_backButton setImage:[UIImage systemImageNamed:@"chevron.left" withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:15 weight:UIImageSymbolWeightSemibold]] forState:UIControlStateNormal];
    _backButton.tintColor = [UIColor whiteColor]; _backButton.backgroundColor = [UIColor colorWithWhite:1 alpha:0.08]; _backButton.layer.cornerRadius = 17;
    [_backButton addTarget:self action:@selector(goBack) forControlEvents:UIControlEventTouchUpInside];
    [_header addSubview:_backButton];
    _titleLabel = [UILabel new]; _titleLabel.text = @"绘图设置"; _titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightBold];
    _titleLabel.textColor = [UIColor whiteColor]; _titleLabel.textAlignment = NSTextAlignmentCenter;
    [_header addSubview:_titleLabel];

    _scroll = [[UIScrollView alloc] init]; _scroll.alwaysBounceVertical = YES;
    _scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    [self.view addSubview:_scroll];
    _content = [[UIStackView alloc] init]; _content.axis = UILayoutConstraintAxisVertical; _content.spacing = 12; _content.translatesAutoresizingMaskIntoConstraints = NO;
    [_scroll addSubview:_content];
    [NSLayoutConstraint activateConstraints:@[
        [_content.topAnchor constraintEqualToAnchor:_scroll.topAnchor constant:8],
        [_content.leadingAnchor constraintEqualToAnchor:_scroll.leadingAnchor constant:14],
        [_content.trailingAnchor constraintEqualToAnchor:_scroll.trailingAnchor constant:-14],
        [_content.bottomAnchor constraintEqualToAnchor:_scroll.bottomAnchor constant:-24],
        [_content.widthAnchor constraintEqualToAnchor:_scroll.widthAnchor constant:-28],
    ]];

    // 实时预览
    VanCard *pc = [VanCard cardWithTitle:@"实时预览"];
    UIStackView *prow = [[UIStackView alloc] init]; prow.axis = UILayoutConstraintAxisHorizontal; prow.spacing = 12; prow.alignment = UIStackViewAlignmentCenter;
    _preview = [[VanPreviewView alloc] initWithFrame:CGRectZero]; _preview.translatesAutoresizingMaskIntoConstraints = NO;
    [[_preview.widthAnchor constraintEqualToConstant:104] setActive:YES];
    [[_preview.heightAnchor constraintEqualToConstant:170] setActive:YES];
    _previewStats = [UILabel new]; _previewStats.numberOfLines = 0;
    _previewStats.font = [UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightBold]; _previewStats.textColor = vanDim();
    _previewStats.text = @"等待数据…";
    UILabel *hint = [UILabel new]; hint.numberOfLines = 0; hint.font = [UIFont systemFontOfSize:10]; hint.textColor = vanDim();
    hint.text = @"注入后每 0.5 秒刷新：\n显示当前读到的框。\n下面的选项即时生效。";
    UIStackView *pcol = [[UIStackView alloc] init]; pcol.axis = UILayoutConstraintAxisVertical; pcol.spacing = 6;
    [pcol addArrangedSubview:_previewStats]; [pcol addArrangedSubview:hint];
    [prow addArrangedSubview:_preview]; [prow addArrangedSubview:pcol];
    [pc.stack addArrangedSubview:prow];
    [_content addArrangedSubview:pc];

    // 框形状
    VanCard *c1 = [VanCard cardWithTitle:@"框形状"];
    [self addTilesTo:c1.stack key:@"shape" kind:0];
    [_content addArrangedSubview:c1];

    // 主题色
    VanCard *c2 = [VanCard cardWithTitle:@"主题色"];
    [self addChipsTo:c2.stack key:@"theme" colorize:YES];
    [_content addArrangedSubview:c2];

    // 框材质
    VanCard *c3 = [VanCard cardWithTitle:@"框材质"];
    [self addChipsTo:c3.stack key:@"frame" colorize:NO];
    [_content addArrangedSubview:c3];

    // 描边
    VanCard *c4 = [VanCard cardWithTitle:nil];
    [self addSwitchTo:c4.stack title:@"描边（黑边衬底，更清楚）" key:@"stroke"];
    [_content addArrangedSubview:c4];

    // 细调
    VanCard *c5 = [VanCard cardWithTitle:@"细调"];
    [self addSliderTo:c5.stack title:@"线宽" key:@"boxWidth" lo:0.5 hi:4.0 step:0.5 unit:nil];
    [self addSliderTo:c5.stack title:@"透明度" key:@"opacity" lo:20 hi:100 step:5 unit:@"%"];
    [self addSliderTo:c5.stack title:@"字号" key:@"fontSize" lo:8 hi:20 step:1 unit:nil];
    [_content addArrangedSubview:c5];

    // 血量样式
    VanCard *c6 = [VanCard cardWithTitle:@"血量样式"];
    [self addTilesTo:c6.stack key:@"hpStyle" kind:1];
    [_content addArrangedSubview:c6];

    // 血量颜色
    VanCard *c7 = [VanCard cardWithTitle:@"血量颜色"];
    [self addChipsTo:c7.stack key:@"hpColor" colorize:YES];
    [_content addArrangedSubview:c7];

    // 血量自定义
    VanCard *c8 = [VanCard cardWithTitle:@"血量自定义"];
    [self addSliderTo:c8.stack title:@"粗细" key:@"hpWidth" lo:1.0 hi:6.0 step:0.5 unit:nil];
    [self addSliderTo:c8.stack title:@"透明度" key:@"hpOpacity" lo:20 hi:100 step:5 unit:@"%"];
    [_content addArrangedSubview:c8];

    // 扫描帧率
    VanCard *c9 = [VanCard cardWithTitle:@"扫描帧率"];
    [self addChipsTo:c9.stack key:@"scanFps" colorize:NO];
    [_content addArrangedSubview:c9];

    // 显示内容
    VanCard *c10 = [VanCard cardWithTitle:@"显示内容"];
    [self addSwitchGridTo:c10.stack];
    [_content addArrangedSubview:c10];

    // 范围与射线
    VanCard *c11 = [VanCard cardWithTitle:@"范围与射线"];
    [self addSliderTo:c11.stack title:@"最远距离 (m)" key:@"maxDist" lo:20 hi:500 step:20 unit:nil];
    [self addSliderTo:c11.stack title:@"预警距离 (m)" key:@"alertDist" lo:5 hi:100 step:5 unit:nil];
    [self addSliderTo:c11.stack title:@"射线粗细" key:@"lineWidth" lo:1.0 hi:5.0 step:0.5 unit:nil];
    [_content addArrangedSubview:c11];

    [self refreshAll];
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.navigationController setNavigationBarHidden:YES animated:NO];
    [self refreshAll];
    __weak typeof(self) me = self;
    _timer = [NSTimer scheduledTimerWithTimeInterval:0.5 repeats:YES block:^(NSTimer *t) { [me refreshPreview]; }];
    [self refreshPreview];
}
- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [_timer invalidate]; _timer = nil;
    [self.navigationController setNavigationBarHidden:NO animated:NO];
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat W = self.view.bounds.size.width, H = self.view.bounds.size.height;
    CGFloat st = self.view.safeAreaInsets.top;
    _header.frame = CGRectMake(0, 0, W, st + 50);
    _backButton.frame = CGRectMake(14, st + 8, 34, 34);
    _titleLabel.frame = CGRectMake(0, st + 10, W, 30);
    _scroll.frame = CGRectMake(0, st + 50, W, H - st - 50);
}
- (void)goBack { [self.navigationController popViewControllerAnimated:YES]; }

- (void)refreshAll {
    for (id r in _refreshers) { void (^b)(void) = r; b(); }
    [self refreshPreview];
}
- (void)refreshPreview {
    NSString *j = van_preview_get();
    _preview.json = j ?: @"";
    NSDictionary *d = j.length ? [NSJSONSerialization JSONObjectWithData:[j dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil] : nil;
    if ([d isKindOfClass:NSDictionary.class]) {
        _previewStats.text = [NSString stringWithFormat:@"人数 %@ · 框 %@\n帧率 %@ · PID %@\n附加 %@ · 读错 %@",
            d[@"chars"] ?: @"0", d[@"n"] ?: @"0", d[@"fps"] ?: @"0", d[@"pid"] ?: @"-1",
            [d[@"att"] intValue] ? @"✅" : @"—", d[@"err"] ?: @"0"];
    } else _previewStats.text = @"等待数据…";
}

// ---- 控件构建 ----
- (void)addChipsTo:(UIStackView *)stack key:(NSString *)key colorize:(BOOL)colorize {
    NSArray<NSString *> *opts = van_options(key);
    UIStackView *row = [[UIStackView alloc] init]; row.axis = UILayoutConstraintAxisHorizontal; row.spacing = 8; row.distribution = UIStackViewDistributionFillEqually; row.translatesAutoresizingMaskIntoConstraints = NO;
    NSMutableArray<UIButton *> *btns = [NSMutableArray array];
    for (NSUInteger i = 0; i < opts.count; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
        [b setTitle:opts[i] forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
        b.layer.cornerRadius = 10;
        [[b.heightAnchor constraintEqualToConstant:36] setActive:YES];
        [b addAction:[UIAction actionWithHandler:^(UIAction *a) { prefs_set(@"VkEsp", key, opts[i]); [self refreshAll]; }] forControlEvents:UIControlEventTouchUpInside];
        [row addArrangedSubview:b]; [btns addObject:b];
    }
    [stack addArrangedSubview:row];
    [_refreshers addObject:^{
        int cur = van_choice(key);
        for (NSUInteger i = 0; i < btns.count; i++) {
            UIButton *b = btns[i]; BOOL sel = ((int)i == cur);
            if (colorize) {
                UIColor *cc = [key isEqualToString:@"theme"] ? van_theme_color((int)i) : van_hp_color((int)i);
                if (sel) { b.backgroundColor = cc; [b setTitleColor:van_text_on(cc) forState:UIControlStateNormal]; }
                else { b.backgroundColor = vanChip(); [b setTitleColor:cc forState:UIControlStateNormal]; }
            } else {
                b.backgroundColor = sel ? vanPurple() : vanChip();
                [b setTitleColor:sel ? [UIColor colorWithWhite:0.08 alpha:1.0] : [UIColor colorWithWhite:0.8 alpha:1.0] forState:UIControlStateNormal];
            }
        }
    }];
}

- (void)addTilesTo:(UIStackView *)stack key:(NSString *)key kind:(int)kind {
    NSArray<NSString *> *opts = van_options(key);
    UIStackView *row = [[UIStackView alloc] init]; row.axis = UILayoutConstraintAxisHorizontal; row.spacing = 10; row.distribution = UIStackViewDistributionFillEqually;
    NSMutableArray<VanTile *> *tiles = [NSMutableArray array];
    for (NSUInteger i = 0; i < opts.count; i++) {
        VanTile *t = [[VanTile alloc] initWithKind:kind index:(int)i title:opts[i]];
        [t addAction:[UIAction actionWithHandler:^(UIAction *a) { prefs_set(@"VkEsp", key, opts[i]); [self refreshAll]; }] forControlEvents:UIControlEventTouchUpInside];
        [row addArrangedSubview:t]; [tiles addObject:t];
    }
    [stack addArrangedSubview:row];
    [_refreshers addObject:^{
        int cur = van_choice(key);
        for (NSUInteger i = 0; i < tiles.count; i++) [tiles[i] setSelectedLook:((int)i == cur)];
    }];
}

- (void)addSliderTo:(UIStackView *)stack title:(NSString *)title key:(NSString *)key lo:(double)lo hi:(double)hi step:(double)step unit:(NSString *)unit {
    UILabel *tl = [UILabel new]; tl.text = title; tl.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium]; tl.textColor = [UIColor whiteColor];
    UILabel *vl = [UILabel new]; vl.font = [UIFont monospacedDigitSystemFontOfSize:14 weight:UIFontWeightRegular]; vl.textColor = vanDim(); vl.textAlignment = NSTextAlignmentRight;
    UIStackView *top = [[UIStackView alloc] initWithArrangedSubviews:@[tl, vl]]; top.axis = UILayoutConstraintAxisHorizontal; top.distribution = UIStackViewDistributionEqualSpacing;
    UISlider *sl = [UISlider new]; sl.minimumValue = (float)lo; sl.maximumValue = (float)hi;
    sl.minimumTrackTintColor = vanPurple(); sl.maximumTrackTintColor = [UIColor colorWithWhite:1 alpha:0.14]; sl.thumbTintColor = [UIColor whiteColor];
    [sl addAction:[UIAction actionWithHandler:^(UIAction *a) {
        UISlider *s = a.sender; double v = round(s.value / step) * step; if (v < lo) v = lo; if (v > hi) v = hi;
        vl.text = van_fmt(v, step, unit);
        double cur = [prefs_get(@"VkEsp", key) doubleValue]; if (fabs(cur - v) < 1e-6) return;
        prefs_set(@"VkEsp", key, @(v));
    }] forControlEvents:UIControlEventValueChanged];
    UIStackView *all = [[UIStackView alloc] initWithArrangedSubviews:@[top, sl]]; all.axis = UILayoutConstraintAxisVertical; all.spacing = 4;
    [stack addArrangedSubview:all];
    __weak UISlider *wsl = sl; __weak UILabel *wvl = vl;
    [_refreshers addObject:^{
        double v = [prefs_get(@"VkEsp", key) doubleValue]; if (v < lo) v = lo; if (v > hi) v = hi;
        wsl.value = (float)v; wvl.text = van_fmt(v, step, unit);
    }];
}

- (void)addSwitchTo:(UIStackView *)stack title:(NSString *)title key:(NSString *)key {
    UILabel *l = [UILabel new]; l.text = title; l.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium]; l.textColor = [UIColor whiteColor];
    UISwitch *sw = [UISwitch new]; sw.onTintColor = vanPurple();
    [sw addAction:[UIAction actionWithHandler:^(UIAction *a) { prefs_set(@"VkEsp", key, @(((UISwitch *)a.sender).isOn)); }] forControlEvents:UIControlEventValueChanged];
    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[l, sw]]; row.axis = UILayoutConstraintAxisHorizontal; row.alignment = UIStackViewAlignmentCenter; row.distribution = UIStackViewDistributionEqualSpacing;
    [stack addArrangedSubview:row];
    __weak UISwitch *wsw = sw;
    [_refreshers addObject:^{ wsw.on = [prefs_get(@"VkEsp", key) boolValue]; }];
}

- (void)addSwitchGridTo:(UIStackView *)stack {
    NSArray<NSArray<NSString *> *> *items = @[@[@"box", @"框"], @[@"name", @"名字"], @[@"hp", @"血量"], @[@"dist", @"距离"], @[@"line", @"射线"], @[@"alert", @"预警"], @[@"team", @"队色"]];
    NSMutableArray<UISwitch *> *sws = [NSMutableArray array];
    for (NSUInteger i = 0; i < items.count; i += 2) {
        UIStackView *row = [[UIStackView alloc] init]; row.axis = UILayoutConstraintAxisHorizontal; row.spacing = 14; row.alignment = UIStackViewAlignmentCenter; row.distribution = UIStackViewDistributionFillEqually;
        for (NSUInteger j = i; j < i + 2; j++) {
            if (j >= items.count) { UIView *pad = [UIView new]; [row addArrangedSubview:pad]; continue; }
            NSString *key = items[j][0];
            UILabel *l = [UILabel new]; l.text = items[j][1]; l.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium]; l.textColor = [UIColor whiteColor];
            UISwitch *sw = [UISwitch new]; sw.onTintColor = vanPurple(); sw.transform = CGAffineTransformMakeScale(0.86, 0.86);
            [sw addAction:[UIAction actionWithHandler:^(UIAction *a) { prefs_set(@"VkEsp", key, @(((UISwitch *)a.sender).isOn)); }] forControlEvents:UIControlEventValueChanged];
            [sws addObject:sw];
            NSInteger idx = (NSInteger)sws.count - 1;
            UIStackView *cell = [[UIStackView alloc] initWithArrangedSubviews:@[l, sw]]; cell.axis = UILayoutConstraintAxisHorizontal; cell.alignment = UIStackViewAlignmentCenter; cell.distribution = UIStackViewDistributionEqualSpacing;
            [row addArrangedSubview:cell];
            [_refreshers addObject:^{ UISwitch *w = sws[idx]; w.on = [prefs_get(@"VkEsp", key) boolValue]; }];
        }
        [stack addArrangedSubview:row];
    }
}
@end

// ---------------- 导入插件（只保留文件导入：JSON 插件包 / .js 脚本） ----------------
static BOOL van_valid_plugin_id(NSString *s) {
    if (!s.length || s.length > 100 || [s hasPrefix:@"."]) return NO;
    return [s rangeOfCharacterFromSet:[[NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.-_"] invertedSet]].location == NSNotFound;
}
static NSString *van_slug(NSString *s) {
    NSMutableString *o = [NSMutableString string];
    for (NSUInteger i = 0; i < s.length && o.length < 60; i++) {
        unichar c = [s characterAtIndex:i];
        if ((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '.' || c == '-' || c == '_') [o appendFormat:@"%C", c];
        else [o appendString:@"_"];
    }
    return o.length ? o : nil;
}
static NSString *van_plugin_installed_path(NSString *identifier) {
    NSString *base = [NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory, NSUserDomainMask, YES).firstObject stringByAppendingPathComponent:@"sources/installed"];
    [NSFileManager.defaultManager createDirectoryAtPath:base withIntermediateDirectories:YES attributes:nil error:nil];
    return [base stringByAppendingPathComponent:[identifier stringByAppendingString:@".json"]];
}
// returns nil on success, else why not
static NSString *van_plugin_import(NSData *data, NSString *filename) {
    if (!data.length) return @"文件是空的";
    NSString *base = [filename stringByDeletingPathExtension] ?: @"plugin";
    NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    id parsed = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    NSMutableDictionary *m = [NSMutableDictionary dictionary];
    if ([parsed isKindOfClass:NSDictionary.class]) {
        NSDictionary *j = parsed;
        NSString *script = [j[@"script"] isKindOfClass:NSString.class] ? j[@"script"] : nil;
        if (!script.length) return @"插件 JSON 里缺少 script 字段";
        [m addEntriesFromDictionary:j];
        m[@"script"] = script;
        NSString *pid = [j[@"id"] isKindOfClass:NSString.class] ? j[@"id"] : nil;
        if (!van_valid_plugin_id(pid)) pid = van_slug(base);
        if (!van_valid_plugin_id(pid)) return @"插件缺少可用的 id";
        m[@"id"] = pid;
        if (![j[@"name"] isKindOfClass:NSString.class] || ![(NSString *)j[@"name"] length]) m[@"name"] = base.length ? base : pid;
        if (![j[@"version"] isKindOfClass:NSString.class]) m[@"version"] = @"1.0";
        if (j[@"prefs"] && ![j[@"prefs"] isKindOfClass:NSArray.class]) [m removeObjectForKey:@"prefs"];
    } else {
        if (!text.length) return @"文件既不是 JSON 插件包，也不是脚本";
        NSString *pid = van_slug(base);
        if (!van_valid_plugin_id(pid)) return @"无法从文件名得到插件 id";
        m[@"id"] = pid; m[@"name"] = base.length ? base : pid; m[@"version"] = @"1.0"; m[@"script"] = text; m[@"imported"] = @YES;
    }
    if ([m[@"id"] isEqualToString:@"VkEsp"]) return @"id 不能是内置的 VkEsp";
    m[@"installed"] = @(NSDate.date.timeIntervalSince1970);
    NSData *out = [NSJSONSerialization dataWithJSONObject:m options:0 error:nil];
    if (!out) return @"插件内容无法保存（不是有效的 JSON 对象）";
    NSString *path = van_plugin_installed_path(m[@"id"]);
    if (![out writeToFile:path atomically:YES]) return @"插件文件写入失败";
    rl_tweak_set(m[@"id"], YES);
    rl_log(@"[PLUGIN] imported %@ (%@, %lu bytes)", m[@"id"], m[@"name"], (unsigned long)[(NSString *)m[@"script"] lengthOfBytesUsingEncoding:NSUTF8StringEncoding]);
    if (g_rl_ready) { NSString *ident = m[@"id"]; dispatch_async(rl_tweak_queue(), ^{ if (!tweak_script_is_running(ident)) tweak_script_set_active(ident, YES); }); }
    dispatch_async(dispatch_get_main_queue(), ^{ [NSNotificationCenter.defaultCenter postNotificationName:SourcesChanged object:nil]; });
    return nil;
}

// ---------------- one tweak's settings (通用：脚本插件) ----------------
@interface TweakPrefsViewController () <UITextFieldDelegate>
@property (nonatomic, copy) NSString *tweak;
@end

@implementation TweakPrefsViewController { NSArray<NSDictionary *> *_rows; }
- (instancetype)initWithTweak:(NSString *)tweak {
    if ((self = [super initWithStyle:UITableViewStyleInsetGrouped])) { _tweak = [tweak copy]; _rows = prefs_schema(tweak) ?: @[]; self.title = tweak_display_name(tweak); }
    return self;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.tableView.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:T(@"Defaults") style:UIBarButtonItemStylePlain target:self action:@selector(defaults)];
}
- (void)viewWillAppear:(BOOL)animated { [super viewWillAppear:animated]; [self.tableView reloadData]; }
- (void)defaults { [self.view endEditing:YES]; prefs_reset(_tweak); [self.tableView reloadData]; }
- (NSArray<NSDictionary *> *)settings { return [_rows filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(NSDictionary *r, id b) { return [r[@"kind"] integerValue] != PrefNote; }]]; }
- (NSString *)notes { NSMutableArray *a = [NSMutableArray array]; for (NSDictionary *r in _rows) if ([r[@"kind"] integerValue] == PrefNote) [a addObject:T(r[@"title"])]; return [a componentsJoinedByString:@"\n"]; }
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s { return (NSInteger)[self settings].count; }
- (NSString *)tableView:(UITableView *)tv titleForFooterInSection:(NSInteger)s { NSString *n = [self notes]; return n.length ? n : nil; }
static NSString *number_text(double v, double step) { return step >= 1 ? [NSString stringWithFormat:@"%.0f", v] : [NSString stringWithFormat:@"%.1f", v]; }
- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    NSDictionary *r = [self settings][ip.row]; NSString *key = r[@"key"]; PrefKind kind = [r[@"kind"] integerValue]; id value = prefs_get(_tweak, key);
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    cell.selectionStyle = UITableViewCellSelectionStyleNone; cell.textLabel.text = T(r[@"title"]); cell.textLabel.numberOfLines = 0;
    __weak typeof(self) me = self; NSString *tweak = _tweak;
    if (kind == PrefSwitch) {
        UISwitch *sw = [UISwitch new]; sw.on = [value boolValue];
        [sw addAction:[UIAction actionWithHandler:^(UIAction *a) { prefs_set(tweak, key, @(((UISwitch *)a.sender).on)); }] forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = sw;
    } else if (kind == PrefSlider) {
        double lo = [r[@"min"] doubleValue], hi = [r[@"max"] doubleValue], step = [r[@"step"] doubleValue] ?: 1;
        cell.textLabel.text = nil;
        UILabel *title = [UILabel new], *shown = [UILabel new]; UISlider *slider = [UISlider new];
        title.text = T(r[@"title"]); title.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody]; title.numberOfLines = 0;
        shown.text = number_text([value doubleValue], step); shown.textColor = UIColor.secondaryLabelColor; shown.font = [UIFont monospacedDigitSystemFontOfSize:17 weight:UIFontWeightRegular];
        [shown setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
        slider.minimumValue = lo; slider.maximumValue = hi; slider.value = [value doubleValue];
        [slider addAction:[UIAction actionWithHandler:^(UIAction *a) { UISlider *s = a.sender; double v = round(s.value / step) * step; v = MIN(hi, MAX(lo, v));
            if (fabs(v - [prefs_get(tweak, key) doubleValue]) < 1e-6) return;
            shown.text = number_text(v, step); prefs_set(tweak, key, @(v)); }] forControlEvents:UIControlEventValueChanged];
        [slider addAction:[UIAction actionWithHandler:^(UIAction *a) { UISlider *s = a.sender; [s setValue:[prefs_get(tweak, key) doubleValue] animated:YES]; }] forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside];
        UIStackView *top = [[UIStackView alloc] initWithArrangedSubviews:@[title, shown]]; top.spacing = 8;
        UIStackView *all = [[UIStackView alloc] initWithArrangedSubviews:@[top, slider]]; all.axis = UILayoutConstraintAxisVertical; all.spacing = 6; all.translatesAutoresizingMaskIntoConstraints = NO;
        [cell.contentView addSubview:all]; UILayoutGuide *g = cell.contentView.layoutMarginsGuide;
        [NSLayoutConstraint activateConstraints:@[[all.topAnchor constraintEqualToAnchor:g.topAnchor constant:2], [all.bottomAnchor constraintEqualToAnchor:g.bottomAnchor constant:-2],
            [all.leadingAnchor constraintEqualToAnchor:g.leadingAnchor], [all.trailingAnchor constraintEqualToAnchor:g.trailingAnchor]]];
    } else if (kind == PrefText) {
        UITextField *field = [[UITextField alloc] initWithFrame:CGRectMake(0, 0, 190, 34)]; field.text = [value description]; field.placeholder = [r[@"default"] description];
        field.textAlignment = NSTextAlignmentRight; field.autocorrectionType = UITextAutocorrectionTypeNo; field.autocapitalizationType = UITextAutocapitalizationTypeNone; field.spellCheckingType = UITextSpellCheckingTypeNo;
        field.returnKeyType = UIReturnKeyDone; field.clearButtonMode = UITextFieldViewModeWhileEditing; field.delegate = self; field.textColor = UIColor.secondaryLabelColor;
        [field addAction:[UIAction actionWithHandler:^(UIAction *a) { UITextField *f = a.sender; prefs_set(tweak, key, f.text.length ? f.text : nil); if (!f.text.length) f.text = [prefs_get(tweak, key) description]; }] forControlEvents:UIControlEventEditingDidEnd];
        cell.accessoryView = field;
    } else if (kind == PrefChoice) {
        NSMutableArray *items = [NSMutableArray array]; NSString *now = [value description];
        UIButtonConfiguration *conf = [UIButtonConfiguration plainButtonConfiguration]; conf.contentInsets = NSDirectionalEdgeInsetsMake(6, 6, 6, 0);
        UIButton *button = [UIButton buttonWithConfiguration:conf primaryAction:nil];
        for (NSString *option in r[@"options"]) { UIAction *a = [UIAction actionWithTitle:T(option) image:nil identifier:nil handler:^(UIAction *act) { prefs_set(tweak, key, option); [me.tableView reloadData]; }];
            a.state = [option isEqualToString:now] ? UIMenuElementStateOn : UIMenuElementStateOff; [items addObject:a]; }
        button.menu = [UIMenu menuWithChildren:items]; button.showsMenuAsPrimaryAction = YES; button.changesSelectionAsPrimaryAction = YES;
        [button sizeToFit]; CGRect f = button.frame; f.size.width = MIN(MAX(f.size.width, 60), 220); f.size.height = 36; button.frame = f;
        cell.accessoryView = button;
    }
    return cell;
}
- (BOOL)textFieldShouldReturn:(UITextField *)field { [field resignFirstResponder]; return YES; }
@end

// ---------------- the list of tweaks ----------------
@interface TweaksViewController () <UIDocumentPickerDelegate>
@end

@implementation TweaksViewController { NSArray<NSString *> *_names; NSArray<NSDictionary *> *_installed; }
- (instancetype)init { return [super initWithStyle:UITableViewStyleInsetGrouped]; }
- (void)viewDidLoad {
    [super viewDidLoad]; self.title = @"注入插件";
    NSMutableArray *a = [NSMutableArray array]; for (NSString *n in rl_tweak_names()) if ([n isEqualToString:@"VkEsp"] && rl_tweak_fits(n)) [a addObject:n]; _names = a;
    self.tableView.backgroundColor = [UIColor colorWithRed:0.02 green:0.03 blue:0.04 alpha:1.0];
    self.tableView.separatorColor = [UIColor colorWithRed:0.0 green:1.0 blue:0.5 alpha:0.18];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(importPlugin)];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(reload) name:SourcesChanged object:nil];
}
- (void)reload {
    NSMutableArray *a = [NSMutableArray array]; for (NSDictionary *p in sources_installed()) if (rl_device_fits(p[@"only"]) && !p[@"app"]) [a addObject:p];       // (tweaks for an app: "Apps" tab)
    _installed = a; [self.tableView reloadData];
}
- (void)viewWillAppear:(BOOL)animated { [super viewWillAppear:animated]; [self reload]; }
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tv { return _installed.count ? 2 : 1; }
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s { return s ? _installed.count : _names.count; }
- (NSString *)tableView:(UITableView *)tv titleForHeaderInSection:(NSInteger)s { return _installed.count ? (s ? @"已导入插件" : @"内置") : @"内置"; }
- (NSString *)tableView:(UITableView *)tv titleForFooterInSection:(NSInteger)s {
    return s ? @"插件直接从文件导入（插件 JSON 或 .js 脚本），开关开着的插件在注入后运行；左滑删除。"
             : @"开关决定下一次「注入」启动哪些插件；已运行的插件保持到本 App 结束。设置即时生效。";
}
- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    NSDictionary *package = ip.section ? _installed[ip.row] : nil; NSString *name = package ? package[@"id"] : _names[ip.row]; BOOL settings = prefs_schema(name).count > 0;
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
    cell.textLabel.text = package ? (package[@"name"] ?: name) : tweak_display_name(name);
    cell.detailTextLabel.text = package ? [NSString stringWithFormat:@"%@%@", package[@"version"] ?: @"", settings ? [@" · " stringByAppendingString:T(@"Settings")] : @""] : settings ? T(@"Settings") : nil; cell.detailTextLabel.textColor = UIColor.secondaryLabelColor;
    cell.selectionStyle = settings ? UITableViewCellSelectionStyleDefault : UITableViewCellSelectionStyleNone;
    if (package) { cell.imageView.image = [UIImage systemImageNamed:@"puzzlepiece.extension"]; __weak UITableViewCell *weak = cell; NSString *shown = cell.textLabel.text;
        sources_icon(package, ^(UIImage *image) { UITableViewCell *c = weak; if (!image || ![c.textLabel.text isEqualToString:shown]) return;
            UIGraphicsImageRenderer *r = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(32, 32)];
            c.imageView.image = [r imageWithActions:^(UIGraphicsImageRendererContext *x) { [[UIBezierPath bezierPathWithRoundedRect:CGRectMake(0, 0, 32, 32) cornerRadius:7] addClip]; [image drawInRect:CGRectMake(0, 0, 32, 32)]; }];
            [c setNeedsLayout]; }); }
    UISwitch *sw = [UISwitch new]; sw.on = rl_tweak_on(name);
    [sw addAction:[UIAction actionWithHandler:^(UIAction *a) { BOOL on = ((UISwitch *)a.sender).on; rl_tweak_set(name, on);
        if (package) dispatch_async(rl_tweak_queue(), ^{ tweak_script_set_active(name, on); }); }] forControlEvents:UIControlEventValueChanged];
    if (settings) {          // the switch, and a chevron beside it
        UIImageView *chevron = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"chevron.right" withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:13 weight:UIImageSymbolWeightSemibold]]];
        chevron.tintColor = UIColor.tertiaryLabelColor;
        UIStackView *both = [[UIStackView alloc] initWithArrangedSubviews:@[sw, chevron]]; both.spacing = 10; both.alignment = UIStackViewAlignmentCenter;
        CGSize size = [both systemLayoutSizeFittingSize:UILayoutFittingCompressedSize]; both.frame = (CGRect){CGPointZero, size}; cell.accessoryView = both;
    } else cell.accessoryView = sw;
    return cell;
}
- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES]; NSString *name = ip.section ? _installed[ip.row][@"id"] : _names[ip.row];
    if (!prefs_schema(name).count) return;
    if ([name isEqualToString:@"VkEsp"]) { [self.navigationController pushViewController:[VanDrawSettingsController new] animated:YES]; return; }
    TweakPrefsViewController *page = [[TweakPrefsViewController alloc] initWithTweak:name]; page.title = ip.section ? (_installed[ip.row][@"name"] ?: name) : tweak_display_name(name);
    [self.navigationController pushViewController:page animated:YES];
}
- (UIContextMenuConfiguration *)tableView:(UITableView *)tv contextMenuConfigurationForRowAtIndexPath:(NSIndexPath *)ip point:(CGPoint)point {
    __weak typeof(self) me = self;
    if (ip.section == 0) {
        NSString *name = _names[ip.row];
        if (![name isEqualToString:@"VkEsp"]) return nil;
        return [UIContextMenuConfiguration configurationWithIdentifier:nil previewProvider:nil actionProvider:^UIMenu * _Nullable(NSArray<UIMenuElement *> * _Nonnull suggested) {
            UIAction *reset = [UIAction actionWithTitle:@"重置绘图设置" image:[UIImage systemImageNamed:@"arrow.counterclockwise"] identifier:nil handler:^(UIAction *a) { prefs_reset(@"VkEsp"); rl_log(@"[Van] VkEsp prefs reset"); }];
            return [UIMenu menuWithTitle:@"Van和平精英" children:@[reset]];
        }];
    }
    NSDictionary *p = _installed[ip.row];
    return [UIContextMenuConfiguration configurationWithIdentifier:nil previewProvider:nil actionProvider:^UIMenu * _Nullable(NSArray<UIMenuElement *> * _Nonnull suggested) {
        UIAction *exp = [UIAction actionWithTitle:@"导出插件" image:[UIImage systemImageNamed:@"square.and.arrow.up"] identifier:nil handler:^(UIAction *a) { [me exportPlugin:p]; }];
        UIAction *del = [UIAction actionWithTitle:@"删除插件" image:[UIImage systemImageNamed:@"trash"] identifier:nil handler:^(UIAction *a) { sources_uninstall(p[@"id"]); [me reload]; }];
        del.attributes = UIMenuElementAttributesDestructive;
        return [UIMenu menuWithTitle:p[@"name"] ?: p[@"id"] children:@[exp, del]];
    }];
}
- (void)exportPlugin:(NSDictionary *)p {
    NSString *ident = p[@"id"];
    NSData *d = [NSData dataWithContentsOfFile:van_plugin_installed_path(ident)];
    if (!d.length) { [self alertText:@"导出失败" msg:@"读不到已安装的插件文件。"]; return; }
    NSString *fn = [NSString stringWithFormat:@"%@-%@.json", ident, p[@"version"] ?: @"1.0"];
    NSString *dst = [NSTemporaryDirectory() stringByAppendingPathComponent:fn];
    if (![d writeToFile:dst atomically:YES]) { [self alertText:@"导出失败" msg:@"写临时文件失败。"]; return; }
    UIActivityViewController *av = [[UIActivityViewController alloc] initWithActivityItems:@[[NSURL fileURLWithPath:dst]] applicationActivities:nil];
    av.popoverPresentationController.sourceView = self.view;
    av.popoverPresentationController.sourceRect = CGRectMake(self.view.bounds.size.width / 2.0, self.view.bounds.size.height / 2.0, 1, 1);
    [self presentViewController:av animated:YES completion:nil];
}
- (BOOL)tableView:(UITableView *)tv canEditRowAtIndexPath:(NSIndexPath *)ip { return ip.section == 1; }
- (UISwipeActionsConfiguration *)tableView:(UITableView *)tv trailingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath *)ip {
    if (ip.section != 1) return nil; NSString *identifier = _installed[ip.row][@"id"];
    return [UISwipeActionsConfiguration configurationWithActions:@[[UIContextualAction contextualActionWithStyle:UIContextualActionStyleDestructive title:T(@"Remove") handler:^(UIContextualAction *a, UIView *v, void (^done)(BOOL)) { sources_uninstall(identifier); done(YES); }]]];
}

// ---------------- 导入插件：只从文件导入 ----------------
- (void)alertText:(NSString *)title msg:(NSString *)msg {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:title message:msg preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)importPlugin {
    NSMutableArray<UTType *> *types = [NSMutableArray arrayWithObjects:UTTypeJSON, UTTypePlainText, nil];
    UTType *js = [UTType typeWithFilenameExtension:@"js"]; if (js) [types addObject:js];
    UIDocumentPickerViewController *p = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:types asCopy:YES];
    p.delegate = self;
    p.allowsMultipleSelection = NO;
    [self presentViewController:p animated:YES completion:nil];
}
- (void)documentPicker:(UIDocumentPickerViewController *)c didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *u = urls.firstObject; if (!u) return;
    [u startAccessingSecurityScopedResource];
    NSData *d = [NSData dataWithContentsOfURL:u];
    [u stopAccessingSecurityScopedResource];
    if (!d.length) { [self alertText:@"导入失败" msg:@"读不到文件内容。"]; return; }
    NSString *err = van_plugin_import(d, u.lastPathComponent ?: @"plugin");
    if (err.length) { [self alertText:@"导入失败" msg:err]; return; }
    [self reload];
    NSString *name = u.lastPathComponent ?: @"plugin";
    rl_log(@"[PLUGIN] import ok: %@", name);
    [self alertText:@"已导入" msg:[NSString stringWithFormat:@"%@ 已加入「已导入插件」，开关已打开。注入后生效。", name]];
}
- (void)documentPickerWasCancelled:(UIDocumentPickerViewController *)controller { }
@end
