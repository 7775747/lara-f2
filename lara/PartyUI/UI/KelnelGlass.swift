//
//  KelnelGlass.swift
//  PartyUI
//
//  Kelnel 文件管理器 · 液态玻璃外观组件（作者：轻舟 QQ 3897925219）
//  给列表垫深色渐变底，把每一行做成半透明玻璃条，并提供「中文名 + 灰色小字」的功能入口行。
//

import SwiftUI

/// 液态玻璃底色：深蓝渐变 + 两个彩色光斑，给整页做透光垫底。
public struct KelnelGlassBackdrop: View {
    public init() {}

    public var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(.sRGB, red: 0.09, green: 0.13, blue: 0.26, opacity: 1.0),
                    Color(.sRGB, red: 0.04, green: 0.06, blue: 0.13, opacity: 1.0)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Circle()
                .fill(Color(.sRGB, red: 0.18, green: 0.62, blue: 0.98, opacity: 0.30))
                .frame(width: 320, height: 320)
                .blur(radius: 90)
                .offset(x: -130, y: -240)
            Circle()
                .fill(Color(.sRGB, red: 0.62, green: 0.36, blue: 0.98, opacity: 0.28))
                .frame(width: 380, height: 380)
                .blur(radius: 110)
                .offset(x: 150, y: 300)
        }
        .ignoresSafeArea()
    }
}

/// 液态玻璃列表：去掉系统不透明白底，换成渐变透光底，深色配色更好读。
public struct KelnelGlassList: ViewModifier {
    public func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background(KelnelGlassBackdrop())
            .preferredColorScheme(.dark)
    }
}

/// 液态玻璃行：把系统列表行改成一块圆角半透明玻璃片。
public struct KelnelGlassRow: ViewModifier {
    public func body(content: Content) -> some View {
        content
            .listRowBackground(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white.opacity(0.07))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.6)
                    )
                    .padding(.vertical, 3)
                    .padding(.horizontal, 10)
            )
            .listRowSeparator(.hidden)
    }
}

/// 液态玻璃卡片容器：整块磨砂 + 细白描边，用于首页信息块。
public struct KelnelGlassCard: ViewModifier {
    public func body(content: Content) -> some View {
        content
            .padding(14)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.16), lineWidth: 0.6)
            )
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }
}


/// 只换底（不改明暗）：给已经自己控制深浅色的页面用。
public struct KelnelGlassPage: ViewModifier {
    public func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background(KelnelGlassBackdrop())
    }
}

public extension View {
    /// 整页液态玻璃底，但沿用页面自己的深浅色设置。
    func kelnelGlassPage() -> some View { modifier(KelnelGlassPage()) }
}

public extension View {
    /// 整页液态玻璃底。
    func kelnelGlassList() -> some View { modifier(KelnelGlassList()) }
    /// 单行玻璃片。
    func kelnelGlassRow() -> some View { modifier(KelnelGlassRow()) }
    /// 整块磨砂卡片。
    func kelnelGlassCard() -> some View { modifier(KelnelGlassCard()) }
}

/// 功能入口行：第一行通俗中文名，第二行灰色小字说明「干什么 / 怎么用」。
public struct KelnelFeatureRow<Destination: View>: View {
    let title: String
    let note: String
    let destination: Destination

    public init(_ title: String, _ note: String, @ViewBuilder destination: () -> Destination) {
        self.title = title
        self.note = note
        self.destination = destination()
    }

    public var body: some View {
        NavigationLink(destination: destination) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.body)
                    .foregroundColor(.primary)
                Text(note)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 2)
        }
        .kelnelGlassRow()
    }
}

/// 页面顶部大标题：玻璃圆角卡，显示 Kelnel 标题和一行说明。
public struct KelnelHero: View {
    let subtitle: String

    public init(subtitle: String) {
        self.subtitle = subtitle
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Kelnel文件管理器")
                .font(.system(.title2, weight: .bold))
                .foregroundColor(.primary)
            Text(subtitle)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Color.white.opacity(0.18), lineWidth: 0.6)
        )
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .listRowInsets(EdgeInsets(top: 8, leading: 10, bottom: 8, trailing: 10))
    }
}
