//  PrefsUI.m - the "Tweaks" tab: every tweak compiled into the app with its switch, and a page of settings for the
//  tweaks that have some (Prefs.m).
#import "Prefs.h"
#import "Bridge.h"
#import "Sources.h"
#import "Script.h"
#import "AppInject.h"
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

// Van: 内置 tweak 的显示名（内部 key 仍是 VkEsp）
static NSString *tweak_display_name(NSString *n) { return [n isEqualToString:@"VkEsp"] ? @"Van和平精英" : n; }

// ---------------- Van: 小窗口实时预览 + 多方案预览 ----------------
@interface VanPreviewView : UIView
@property (nonatomic, copy) NSString *json;
@end
@implementation VanPreviewView
- (instancetype)initWithFrame:(CGRect)f {
    if ((self = [super initWithFrame:f])) {
        self.backgroundColor = [UIColor colorWithRed:0.0 green:0.015 blue:0.02 alpha:1.0];
        self.layer.cornerRadius = 8; self.layer.borderWidth = 1;
        self.layer.borderColor = [UIColor colorWithRed:0 green:1 blue:0.5 alpha:0.4].CGColor;
        self.contentMode = UIViewContentModeRedraw;
    }
    return self;
}
- (void)setJson:(NSString *)j { _json = [j copy]; [self setNeedsDisplay]; }
- (void)drawRect:(CGRect)r {
    CGContextRef c = UIGraphicsGetCurrentContext();
    NSDictionary *d = _json.length ? [NSJSONSerialization JSONObjectWithData:[_json dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil] : nil;
    NSDictionary *at = @{NSFontAttributeName: [UIFont monospacedSystemFontOfSize:9 weight:UIFontWeightMedium],
                         NSForegroundColorAttributeName: [UIColor colorWithWhite:0.55 alpha:1.0]};
    if (![d isKindOfClass:NSDictionary.class]) {
        [@"等待数据..." drawAtPoint:CGPointMake(8, 8) withAttributes:at];
        return;
    }
    double sw = [d[@"w"] doubleValue] ?: 402.0, sh = [d[@"h"] doubleValue] ?: 874.0;
    double s = MIN(r.size.width / sw, r.size.height / sh);
    double ox = (r.size.width - sw * s) / 2.0, oy = (r.size.height - sh * s) / 2.0;
    CGContextSetStrokeColorWithColor(c, [UIColor colorWithWhite:0.25 alpha:1.0].CGColor);
    CGContextSetLineWidth(c, 1.0);
    CGContextStrokeRect(c, CGRectMake(ox, oy, sw * s, sh * s));
    for (NSArray *b in d[@"b"]) {
        if (![b isKindOfClass:NSArray.class] || b.count < 6) continue;
        double x = [b[0] doubleValue] * s + ox, y = [b[1] doubleValue] * s + oy;
        double w = MAX(2.0, [b[2] doubleValue] * s), h = MAX(3.0, [b[3] doubleValue] * s);
        BOOL enemy = [b[4] boolValue];
        double hp = [b[5] doubleValue];
        UIColor *col = enemy ? [UIColor colorWithRed:0 green:1 blue:0.5 alpha:1] : [UIColor colorWithRed:1 green:0.83 blue:0 alpha:1];
        CGContextSetStrokeColorWithColor(c, col.CGColor); CGContextSetLineWidth(c, 1.2);
        CGContextStrokeRect(c, CGRectMake(x, y, w, h));
        if (hp >= 0) { CGContextSetFillColorWithColor(c, col.CGColor); CGContextFillRect(c, CGRectMake(x - 3, y + h * (1.0 - hp), 2, h * hp)); }
    }
    NSString *t = [NSString stringWithFormat:@"人数 %@ · 框 %@", d[@"chars"] ?: @"0", d[@"n"] ?: @"0"];
    [t drawAtPoint:CGPointMake(4, 3) withAttributes:at];
}
@end

@interface VanStyleThumb : UIView
@property (nonatomic, assign) int preset;
@end
@implementation VanStyleThumb
- (instancetype)initWithFrame:(CGRect)f {
    if ((self = [super initWithFrame:f])) {
        self.backgroundColor = [UIColor colorWithRed:0.0 green:0.015 blue:0.02 alpha:1.0];
        self.layer.cornerRadius = 6; self.layer.borderWidth = 1;
        self.layer.borderColor = [UIColor colorWithWhite:0.25 alpha:1.0].CGColor;
        self.contentMode = UIViewContentModeRedraw;
    }
    return self;
}
- (void)setPreset:(int)p { _preset = p; [self setNeedsDisplay]; }
- (void)drawRect:(CGRect)r {
    CGContextRef c = UIGraphicsGetCurrentContext();
    BOOL name = NO, hp = NO, dist = NO, line = NO, alert = NO; CGFloat lw = 1.5;
    switch (_preset % 4) {
        case 0: name = YES; hp = YES; dist = YES; lw = 1.5; break;
        case 1: lw = 1.0; break;
        case 2: name = YES; hp = YES; dist = YES; line = YES; alert = YES; lw = 2.0; break;
        case 3: hp = YES; line = YES; lw = 1.8; break;
    }
    CGRect boxes[3] = { {r.size.width*0.16, r.size.height*0.20, r.size.width*0.22, r.size.height*0.42},
                        {r.size.width*0.50, r.size.height*0.26, r.size.width*0.18, r.size.height*0.34},
                        {r.size.width*0.68, r.size.height*0.56, r.size.width*0.16, r.size.height*0.30} };
    BOOL enemy[3] = { YES, NO, YES };
    for (int i = 0; i < 3; i++) {
        UIColor *col = enemy[i] ? [UIColor colorWithRed:0 green:1 blue:0.5 alpha:1] : [UIColor colorWithRed:1 green:0.83 blue:0 alpha:1];
        CGContextSetStrokeColorWithColor(c, col.CGColor); CGContextSetLineWidth(c, lw);
        CGContextStrokeRect(c, boxes[i]);
        if (hp) { CGContextSetFillColorWithColor(c, col.CGColor); CGContextFillRect(c, CGRectMake(boxes[i].origin.x - 3, boxes[i].origin.y, 2, boxes[i].size.height * (i == 1 ? 0.5 : 0.9))); }
        if (line) { CGContextSetStrokeColorWithColor(c, [UIColor colorWithRed:0 green:0.9 blue:1 alpha:1].CGColor); CGContextSetLineWidth(c, 1.0);
            CGContextMoveToPoint(c, r.size.width / 2, r.size.height); CGContextAddLineToPoint(c, CGRectGetMidX(boxes[i]), CGRectGetMaxY(boxes[i])); CGContextStrokePath(c); }
        if (alert && enemy[i]) { CGContextSetFillColorWithColor(c, [UIColor colorWithRed:1 green:0.22 blue:0.19 alpha:1].CGColor);
            CGContextMoveToPoint(c, CGRectGetMidX(boxes[i]), boxes[i].origin.y - 2); CGContextAddLineToPoint(c, CGRectGetMidX(boxes[i]) - 3, boxes[i].origin.y - 7); CGContextAddLineToPoint(c, CGRectGetMidX(boxes[i]) + 3, boxes[i].origin.y - 7); CGContextClosePath(c); CGContextFillPath(c); }
        if (name) { [[NSString stringWithFormat:@"P%d", i + 1] drawAtPoint:CGPointMake(boxes[i].origin.x, boxes[i].origin.y - 10)
            withAttributes:@{NSFontAttributeName: [UIFont monospacedSystemFontOfSize:6 weight:UIFontWeightBold], NSForegroundColorAttributeName: col}]; }
        if (dist) { [[NSString stringWithFormat:@"%dm", 60 + i * 40] drawAtPoint:CGPointMake(boxes[i].origin.x, CGRectGetMaxY(boxes[i]) + 1)
            withAttributes:@{NSFontAttributeName: [UIFont monospacedSystemFontOfSize:6 weight:UIFontWeightBold], NSForegroundColorAttributeName: [UIColor colorWithRed:0 green:0.9 blue:1 alpha:1]}]; }
    }
}
@end

static NSArray<NSDictionary *> *van_presets(void) {
    return @[
        @{@"name": @"经典", @"desc": @"方框+血条+名字+距离 · 敌绿/非敌黄 · 框2 线1.5",
          @"keys": @{@"box": @YES, @"name": @YES, @"hp": @YES, @"dist": @YES, @"line": @NO, @"alert": @NO, @"team": @YES, @"boxWidth": @2, @"lineWidth": @1.5, @"hpWidth": @3}},
        @{@"name": @"极简", @"desc": @"只画方框 · 框1.5",
          @"keys": @{@"box": @YES, @"name": @NO, @"hp": @NO, @"dist": @NO, @"line": @NO, @"alert": @NO, @"team": @YES, @"boxWidth": @1.5}},
        @{@"name": @"全开", @"desc": @"方框+名字+血条+距离+射线+预警 · 框2.5 线2",
          @"keys": @{@"box": @YES, @"name": @YES, @"hp": @YES, @"dist": @YES, @"line": @YES, @"alert": @YES, @"team": @YES, @"boxWidth": @2.5, @"lineWidth": @2, @"hpWidth": @3}},
        @{@"name": @"透视", @"desc": @"方框+射线+血条 · 框2 线2",
          @"keys": @{@"box": @YES, @"name": @NO, @"hp": @YES, @"dist": @NO, @"line": @YES, @"alert": @NO, @"team": @YES, @"boxWidth": @2, @"lineWidth": @2}},
    ];
}

// ---------------- one tweak's settings ----------------
@interface TweakPrefsViewController () <UITextFieldDelegate>
@property (nonatomic, copy) NSString *tweak;
@property (nonatomic, strong) VanPreviewView *vanPreview;
@property (nonatomic, strong) UILabel *vanCount;
@property (nonatomic, strong) NSTimer *vanTimer;
@end

@implementation TweakPrefsViewController { NSArray<NSDictionary *> *_rows; }
- (instancetype)initWithTweak:(NSString *)tweak {
    if ((self = [super initWithStyle:UITableViewStyleInsetGrouped])) { _tweak = [tweak copy]; _rows = prefs_schema(tweak) ?: @[]; self.title = tweak_display_name(tweak); }
    return self;
}
- (BOOL)isVan { return [_tweak isEqualToString:@"VkEsp"]; }
- (void)viewDidLoad {
    [super viewDidLoad];
    self.tableView.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:T(@"Defaults") style:UIBarButtonItemStylePlain target:self action:@selector(defaults)];
    if ([self isVan]) [self setupVanHeader];
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    if ([self isVan]) {
        [self.vanTimer invalidate];
        __weak typeof(self) me = self;
        self.vanTimer = [NSTimer scheduledTimerWithTimeInterval:0.25 repeats:YES block:^(NSTimer *t) { [me refreshVanPreview]; }];
        [self refreshVanPreview];
        [self.tableView reloadData];
    }
}
- (void)viewWillDisappear:(BOOL)animated { [super viewWillDisappear:animated]; [self.vanTimer invalidate]; self.vanTimer = nil; }
- (void)setupVanHeader {
    CGFloat w = self.tableView.bounds.size.width ?: 390;
    UIView *h = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 268)];
    self.vanPreview = [[VanPreviewView alloc] initWithFrame:CGRectMake(14, 8, 118, 236)];
    [h addSubview:self.vanPreview];
    self.vanCount = [[UILabel alloc] initWithFrame:CGRectMake(142, 10, w - 156, 44)];
    self.vanCount.numberOfLines = 0;
    self.vanCount.font = [UIFont monospacedSystemFontOfSize:12 weight:UIFontWeightBold];
    self.vanCount.textColor = [UIColor colorWithRed:0 green:1 blue:0.5 alpha:1];
    self.vanCount.text = @"实时预览\n等待数据…";
    [h addSubview:self.vanCount];
    UILabel *hint = [[UILabel alloc] initWithFrame:CGRectMake(142, 60, w - 156, 150)];
    hint.numberOfLines = 0;
    hint.font = [UIFont monospacedSystemFontOfSize:9 weight:UIFontWeightRegular];
    hint.textColor = [UIColor colorWithWhite:0.6 alpha:1];
    hint.text = @"小窗口实时预览：显示当前读到的框（注入后每 0.5 秒刷新）。\n下方「多方案预览」：点一行就把该方案的开关/样式写进插件设置。";
    [h addSubview:hint];
    self.tableView.tableHeaderView = h;
}
- (void)refreshVanPreview {
    NSString *j = van_preview_get();
    self.vanPreview.json = j ?: @"";
    NSDictionary *d = j.length ? [NSJSONSerialization JSONObjectWithData:[j dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil] : nil;
    if ([d isKindOfClass:NSDictionary.class]) self.vanCount.text = [NSString stringWithFormat:@"实时预览\n人数 %@ · 框 %@", d[@"chars"] ?: @"0", d[@"n"] ?: @"0"];
    else self.vanCount.text = @"实时预览\n等待数据…";
}
- (void)defaults { [self.view endEditing:YES]; prefs_reset(_tweak); [self.tableView reloadData]; }
- (NSArray<NSDictionary *> *)settings { return [_rows filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(NSDictionary *r, id b) { return [r[@"kind"] integerValue] != PrefNote; }]]; }
- (NSString *)notes { NSMutableArray *a = [NSMutableArray array]; for (NSDictionary *r in _rows) if ([r[@"kind"] integerValue] == PrefNote) [a addObject:T(r[@"title"])]; return [a componentsJoinedByString:@"\n"]; }
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tv { return [self isVan] ? 2 : 1; }
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s { if ([self isVan] && s == 0) return (NSInteger)van_presets().count; return (NSInteger)[self settings].count; }
- (NSString *)tableView:(UITableView *)tv titleForHeaderInSection:(NSInteger)s {
    if ([self isVan]) return s == 0 ? @"多方案预览（点一行套用）" : @"开关与样式";
    return nil;
}
- (CGFloat)tableView:(UITableView *)tv heightForRowAtIndexPath:(NSIndexPath *)ip {
    if ([self isVan] && ip.section == 0) return 68;
    return UITableViewAutomaticDimension;
}
- (NSString *)tableView:(UITableView *)tv titleForFooterInSection:(NSInteger)s {
    return s == [self numberOfSectionsInTableView:tv] - 1 ? [self notes] : nil;
}
static NSString *number_text(double v, double step) { return step >= 1 ? [NSString stringWithFormat:@"%.0f", v] : [NSString stringWithFormat:@"%.1f", v]; }
- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    if ([self isVan] && ip.section == 0) {
        NSDictionary *p = van_presets()[ip.row];
        UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
        VanStyleThumb *t = [[VanStyleThumb alloc] initWithFrame:CGRectMake(0, 0, 86, 52)];
        t.preset = (int)ip.row;
        cell.accessoryView = t;
        cell.textLabel.text = p[@"name"];
        cell.textLabel.font = [UIFont monospacedSystemFontOfSize:14 weight:UIFontWeightBold];
        cell.textLabel.textColor = [UIColor colorWithRed:0 green:1 blue:0.5 alpha:1];
        cell.detailTextLabel.text = p[@"desc"];
        cell.detailTextLabel.font = [UIFont monospacedSystemFontOfSize:9 weight:UIFontWeightRegular];
        cell.detailTextLabel.numberOfLines = 2;
        return cell;
    }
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
- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    if ([self isVan] && ip.section == 0) {
        NSDictionary *p = van_presets()[ip.row]; NSDictionary *keys = p[@"keys"];
        for (NSString *k in keys) prefs_set(_tweak, k, keys[k]);
        [tv reloadData];
        rl_log(@"[Van] preset applied: %@", p[@"name"]);
    }
}
- (BOOL)textFieldShouldReturn:(UITextField *)field { [field resignFirstResponder]; return YES; }
@end

// ---------------- the list of tweaks ----------------
// Two sections: the tweaks compiled into the app, and the ones installed from sources (Sources.m). A tweak of the
// second kind is known by its package identifier; its row shows the package's name and icon.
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
- (NSString *)tableView:(UITableView *)tv titleForHeaderInSection:(NSInteger)s { return _installed.count ? (s ? T(@"From sources") : T(@"Built in")) : nil; }
- (NSString *)tableView:(UITableView *)tv titleForFooterInSection:(NSInteger)s {
    return s ? T(@"A tweak from a source starts and stops with its switch. Swipe a row to remove it.")
             : T(@"A switch chooses what the next Inject starts; a tweak that is already running stays until this app ends. Settings apply at once.");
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
    TweakPrefsViewController *page = [[TweakPrefsViewController alloc] initWithTweak:name]; page.title = ip.section ? (_installed[ip.row][@"name"] ?: name) : tweak_display_name(name);
    [self.navigationController pushViewController:page animated:YES];
}
- (BOOL)tableView:(UITableView *)tv canEditRowAtIndexPath:(NSIndexPath *)ip { return ip.section == 1; }
- (UISwipeActionsConfiguration *)tableView:(UITableView *)tv trailingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath *)ip {
    if (ip.section != 1) return nil; NSString *identifier = _installed[ip.row][@"id"];
    return [UISwipeActionsConfiguration configurationWithActions:@[[UIContextualAction contextualActionWithStyle:UIContextualActionStyleDestructive title:T(@"Remove") handler:^(UIContextualAction *a, UIView *v, void (^done)(BOOL)) { sources_uninstall(identifier); done(YES); }]]];
}

// ---------------- 导入插件（加源 URL 或从 JSON 文件读 url） ----------------
- (void)alertText:(NSString *)title msg:(NSString *)msg {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:title message:msg preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)addSourceURL:(NSString *)url {
    url = [url stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (url.length < 6) return;
    NSString *err = sources_add(url);
    if (err.length) { [self alertText:@"导入失败" msg:err]; return; }
    sources_refresh(^{});
    rl_log(@"[Van] source added: %@", url);
}
- (void)importPlugin {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"导入插件" message:@"输入插件源 URL（repo.json 或源目录），或从 JSON 文件导入（文件里要有 url 字段）。" preferredStyle:UIAlertControllerStyleAlert];
    [a addTextFieldWithConfigurationHandler:^(UITextField *f) {
        f.placeholder = @"https://…/repo.json";
        f.autocapitalizationType = UITextAutocapitalizationTypeNone;
        f.autocorrectionType = UITextAutocorrectionTypeNo;
        f.keyboardType = UIKeyboardTypeURL;
    }];
    [a addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"从文件…" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) {
        UIDocumentPickerViewController *p = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[UTTypeJSON] asCopy:YES];
        p.delegate = self;
        [self presentViewController:p animated:YES completion:nil];
    }]];
    [a addAction:[UIAlertAction actionWithTitle:@"添加源" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) {
        [self addSourceURL:a.textFields.firstObject.text ?: @""];
    }]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)documentPicker:(UIDocumentPickerViewController *)c didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *u = urls.firstObject; if (!u) return;
    NSData *d = [NSData dataWithContentsOfURL:u];
    NSDictionary *j = d ? [NSJSONSerialization JSONObjectWithData:d options:0 error:nil] : nil;
    NSString *url = [j isKindOfClass:NSDictionary.class] && [j[@"url"] isKindOfClass:NSString.class] ? j[@"url"] : nil;
    if (!url.length) { [self alertText:@"导入失败" msg:@"文件里没有 url 字段（需要插件源 JSON）。"]; return; }
    [self addSourceURL:url];
}
@end
