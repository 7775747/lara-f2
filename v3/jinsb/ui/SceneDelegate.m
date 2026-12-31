//  SceneDelegate.m - Van: dark theme, two tabs (Van内核 / 注入插件).

#import "SceneDelegate.h"
#import "ViewController.h"
#import "Prefs.h"
#import "Sources.h"
#import "AppInject.h"

@interface SceneDelegate ()

@end

@implementation SceneDelegate


- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions {
    static dispatch_once_t once; dispatch_once(&once, ^{ prefs_keep_copy(); });

    UIColor *bg   = [UIColor colorWithRed:0.02 green:0.03 blue:0.04 alpha:1.0];
    UIColor *neon = [UIColor colorWithRed:0.0 green:1.0 blue:0.5 alpha:1.0];
    UIColor *cyan = [UIColor colorWithRed:0.0 green:0.9 blue:1.0 alpha:1.0];
    UIFont *tabFont = [UIFont monospacedSystemFontOfSize:10 weight:UIFontWeightBold];
    UIColor *dimColor = [UIColor colorWithWhite:0.55 alpha:1.0];

    UITabBarAppearance *ta = [UITabBarAppearance new];
    [ta configureWithOpaqueBackground];
    ta.backgroundColor = bg;
    ta.shadowColor = [neon colorWithAlphaComponent:0.45];
    ta.stackedLayoutAppearance.normal.iconColor = dimColor;
    ta.stackedLayoutAppearance.normal.titleTextAttributes = @{ NSForegroundColorAttributeName: dimColor, NSFontAttributeName: tabFont };
    ta.stackedLayoutAppearance.selected.iconColor = neon;
    ta.stackedLayoutAppearance.selected.titleTextAttributes = @{ NSForegroundColorAttributeName: neon, NSFontAttributeName: tabFont };
    UITabBar.appearance.standardAppearance = ta;
    UITabBar.appearance.scrollEdgeAppearance = ta;
    UITabBar.appearance.tintColor = neon;

    UINavigationBarAppearance *na = [UINavigationBarAppearance new];
    [na configureWithOpaqueBackground];
    na.backgroundColor = bg;
    na.shadowColor = [cyan colorWithAlphaComponent:0.35];
    na.titleTextAttributes = @{ NSForegroundColorAttributeName: neon, NSFontAttributeName: [UIFont monospacedSystemFontOfSize:15 weight:UIFontWeightBold] };
    UINavigationBar.appearance.standardAppearance = na;
    UINavigationBar.appearance.scrollEdgeAppearance = na;
    UINavigationBar.appearance.tintColor = cyan;

    self.window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.window.backgroundColor = bg;

    // two tabs: the Van kernel console, and the injected tweaks (only Van和平精英)
    UINavigationController *log = [[UINavigationController alloc] initWithRootViewController:[MainViewController new]];
    log.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Van内核" image:[UIImage systemImageNamed:@"cpu"] tag:0];
    UINavigationController *tweaks = [[UINavigationController alloc] initWithRootViewController:[TweaksViewController new]];
    tweaks.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"注入插件" image:[UIImage systemImageNamed:@"puzzlepiece.extension"] tag:1];

    UITabBarController *tabs = [UITabBarController new];
    tabs.viewControllers = @[log, tweaks];
    tabs.view.backgroundColor = bg;
    if ([NSProcessInfo.processInfo.arguments containsObject:@"tab=tweaks"]) tabs.selectedIndex = 1;
    self.window.rootViewController = tabs;
    [log.viewControllers.firstObject loadViewIfNeeded];      // the log's controller reads the launch arguments, whichever tab is in front
}


- (void)sceneDidDisconnect:(UIScene *)scene {
}


- (void)sceneDidBecomeActive:(UIScene *)scene {
}


- (void)sceneWillResignActive:(UIScene *)scene {
}


- (void)sceneWillEnterForeground:(UIScene *)scene {
}


- (void)sceneDidEnterBackground:(UIScene *)scene {
}


@end
