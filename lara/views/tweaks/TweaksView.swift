//
//  TweaksView.swift
//  lara
//
//  Created by lunginspector on 5/3/26.
//

import SwiftUI

struct TweaksView: View {
    @AppStorage("logsdisplaymode") private var selectedlogsdisplaymode: logsdisplaymode = .toolbar
    @ObservedObject var mgr: laramgr

    var body: some View {
        NavigationStack {
            List {
                Section {
                    KelnelHero(subtitle: "每个功能下面一行灰字：干什么、怎么用。点进去按页里的按钮操作。")
                }

                Section(header: HeaderLabel(text: "主屏与桌面", icon: "house")) {
                    KelnelFeatureRow("远程调用改界面", "接管桌面进程来改界面，图标、Dock、状态栏这些都在里面。先在首页跑通注入并初始化系统。") {
                        RemoteView(mgr: mgr)
                    }
                    .disabled(!mgr.rcready)

                    KelnelFeatureRow("液态玻璃", "开关 iOS 27 的毛玻璃和反光效果，页里带预览；改完重启桌面才生效。") {
                        LiquidGlassView()
                    }
                    .disabled(!mgr.vfsready)

                    KelnelFeatureRow("桌面工具", "桌面布局、图标排列、Dock、小组件的一批小开关，勾上就改。") {
                        SpringBoardView(mgr: mgr)
                    }
                    .disabled(!mgr.vfsready)

                    KelnelFeatureRow("动画变速", "调应用打开收起的动画快慢，数值越小越快；改完点应用再看效果。") {
                        FluidityTweakView(mgr: mgr)
                    }
                    .disabled(!mgr.rcready)

                    KelnelFeatureRow("圆柱翻页特效", "老牌 3D 圆柱翻桌面动效，作者标了「还在修」，打开后可能没反应。") {
                        CylinderTweaksView(mgr: mgr)
                    }
                    .disabled(!mgr.dsready)
                }

                Section(header: HeaderLabel(text: "锁屏", icon: "lock")) {
                    KelnelFeatureRow("锁屏密码键盘主题", "换解锁时数字键盘的皮肤，选好主题再点应用，锁屏一下就能看到。") {
                        PasscodeView(mgr: mgr)
                    }
                    .disabled(!mgr.sbxready)
                }

                Section(header: HeaderLabel(text: "应用", icon: "app")) {
                    KelnelFeatureRow("应用卡片改图", "把后台卡片或桌面卡片换成你自己的图片，挑图后点应用。") {
                        CardView()
                    }
                    .disabled(!mgr.vfsready)

                    KelnelFeatureRow("应用解密", "把已装应用的加密文件解出来备份或备用，列表里选应用就行。") {
                        DecryptView()
                    }
                    .disabled(!mgr.sbxready)

                    KelnelFeatureRow("三应用安装限制绕过", "去掉系统自带的「只能装三个应用」这条限制，点一下即生效。") {
                        AppsView()
                    }
                    .disabled(!mgr.sbxready)

                    KelnelFeatureRow("解除应用黑名单", "把被系统拉黑的 Bundle ID 从黑名单里删掉，删完重启被拦的应用。") {
                        WhitelistView()
                    }
                    .disabled(!mgr.sbxready)

                    KelnelFeatureRow("开启 JIT", "给指定应用打开 JIT 编译权限，模拟器、脚本工具常用；选应用后重启它。") {
                        JitView()
                    }
                    .disabled(!mgr.sbxready)

                    KelnelFeatureRow("相机调整", "相机的一批小开关，按项填好后重启相机进程生效。") {
                        CameraTweaksView(mgr: mgr)
                    }
                    .disabled(!mgr.sbxready && !mgr.vfsready)
                }

                Section(header: HeaderLabel(text: "界面", icon: "eye")) {
                    KelnelFeatureRow("动画调整", "系统各处动画的开关和时长，按项勾选，改完重启桌面。") {
                        AnimationTweaksView(mgr: mgr)
                    }
                    .disabled(!mgr.sbxready && !mgr.vfsready)

                    KelnelFeatureRow("界面杂项（dirtyZero）", "零碎的界面开关合集，一项一项勾，慎用来源不明的组合。") {
                        dirtyZeroView()
                    }
                    .disabled(!mgr.vfsready)

                    KelnelFeatureRow("隐藏图标显示", "把系统默认藏起来的图标（已购项目之类）放到桌面上，选好再点应用。") {
                        ShowHiddenIconsView(mgr: mgr)
                    }
                    .disabled(!mgr.sbxready && !mgr.vfsready)

                    KelnelFeatureRow("设备参数改写", "改设备型号、支持能力等标识，改完必须重启；改前记下原值好还原。") {
                        GestaltView(mgr: mgr)
                    }
                    .disabled(!mgr.sbxready)

                    KelnelFeatureRow("字体替换", "换系统字体，挑字体文件后点应用，重启生效；页里可换字体源。") {
                        FontPicker(mgr: mgr)
                    }
                    .disabled(!mgr.vfsready)

                    KelnelFeatureRow("系统颜色替换", "改系统主题色的取值，填错就点重置恢复默认。") {
                        SystemColor(mgr: mgr)
                    }
                    .disabled(!mgr.sbxready || !mgr.vfsready)
                }

                Section(header: HeaderLabel(text: "系统", icon: "gear")) {
                    KelnelFeatureRow("系统调整", "系统级开关合集，按项打开，改完重启桌面看效果。") {
                        SystemTweaksView(mgr: mgr)
                    }
                    .disabled(!mgr.sbxready && !mgr.vfsready)

                    KelnelFeatureRow("隐藏功能开关", "打开系统自带但没露出的功能旗标，可按名字自己加一条。") {
                        FeatureFlagsView(mgr: mgr)
                    }
                    .disabled(!mgr.sbxready && !mgr.vfsready)

                    KelnelFeatureRow("清理运行缓存", "清掉 /var 下的系统运行缓存，清完重启一次更干净。") {
                        VarCleanView()
                    }
                    .disabled(!mgr.sbxready)

                    KelnelFeatureRow("自定义文件覆盖", "自己挑一个文件，用你的文件盖掉它；盖前先备份。") {
                        CustomView(mgr: mgr)
                    }
                    .disabled(!mgr.vfsready)

                    KelnelFeatureRow("系统更新开关", "关掉系统自动升级，避免夜里偷偷更新；可随时再打开。") {
                        OTAView(mgr: mgr)
                    }

                    KelnelFeatureRow("屏幕使用时间", "关掉家长控制和使用时间限制，页里能看状态和后台服务。") {
                        ScreenTimeView(mgr: mgr)
                    }
                }

                Section(header: HeaderLabel(text: "Cyanide 移植功能", icon: "shippingbox")) {
                    KelnelFeatureRow("桌面 · 锁屏", "从 Cyanide 搬来的一批主屏、桌面动效、锁屏开关，按项勾选。") {
                        CyanideHomeTweaksView(mgr: mgr)
                    }
                    .disabled(!mgr.dsready)

                    KelnelFeatureRow("状态栏 · 主题 · 系统", "状态栏、主题、系统类的开关合集，勾完重启桌面。") {
                        CyanideStatusHubView(mgr: mgr)
                    }
                    .disabled(!mgr.dsready)

                    KelnelFeatureRow("工具与 JS 脚本", "批处理工具和 JS 小脚本，装好插件后在页里直接跑。") {
                        CyanideToolsView()
                    }
                    .disabled(!mgr.dsready)
                }

                Section(header: HeaderLabel(text: "已失效", icon: "exclamationmark.triangle.fill")) {
                    KelnelFeatureRow("DarkBoard（测试中）", "旧版图标主题功能，作者已停用，入口暂时锁着。") {
                        DarkBoardView()
                    }
                    .disabled(true)
                }

                Section {
                    KelnelFeatureRow("更多工具", "ASLR、崩溃后台、沙盒令牌、PID 这些零散工具的集合。") {
                        ToolsView()
                    }
                }
            }
            .kelnelGlassList()
            .disabled(!mgr.dsready)
            .navigationTitle("Kelnel 功能")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    NavigationLink(destination: LaraTweakLoaderView()) {
                        Label("脚本加载", systemImage: "switch.2").labelStyle(.titleAndIcon)
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    if selectedlogsdisplaymode == .toolbar {
                        Button(action: {
                            mgr.showLogs.toggle()
                        }) {
                            Image(systemName: "terminal")
                        }
                    }
                }
            }
        }
    }
}
