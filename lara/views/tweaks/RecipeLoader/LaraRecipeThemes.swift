import SwiftUI
import UniformTypeIdentifiers

struct LaraRecipeIcon: View {
    @ObservedObject var store: LaraRecipeStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let id: String
    let size: CGFloat
    @State private var lifted = false
    private static let titles = ["MobileSMS": "信息", "mobilesafari": "浏览器", "camera": "相机",
                                 "mobilemail": "邮件", "mobileslideshow": "照片", "mobilecal": "日历",
                                 "Preferences": "设置", "mobilephone": "电话", "mobiletimer": "时钟",
                                 "mobilenotes": "备忘录", "MobileAddressBook": "通讯录", "AppStore": "应用商店"]
    var body: some View {
        let options = store.options
        let key = String(id.split(separator: ".").last ?? "")
        let name = Self.titles[key] ?? key.prefix(1).uppercased() + key.dropFirst()
        let side = size * (options.scale ?? 1)
        let bounce = store.output[.bounce] == "true" && !reduceMotion
        VStack(spacing: 6) {
            if let data = store.icons.images[id], let image = UIImage(data: data) {
                Image(uiImage: image).resizable().frame(width: side, height: side)
                    .clipShape(RoundedRectangle(cornerRadius: side * (options.radius ?? 13.5) / 60, style: .continuous))
                    .saturation(store.output[.grayscale] == "true" ? 0 : 1)
                    .shadow(color: .black.opacity(0.18), radius: 3, y: 2)
                    .offset(y: lifted ? -10 : 0)
            }
            if !options.hideLabels { Text(name).font(.caption2.weight(.medium)).lineLimit(1).minimumScaleFactor(0.65) }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore).accessibilityLabel(name)
        .onTapGesture {
            guard bounce, !lifted else { return }
            withAnimation(.easeOut(duration: 0.12)) { lifted = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { lifted = false }
            }
        }
    }
}

struct LaraRecipePreview: View {
    @ObservedObject var store: LaraRecipeStore
    var body: some View {
        let count = store.columns
        let width = CGFloat(310 / count)
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Label(store.icons.name, systemImage: "square.stack.3d.up.fill").font(.subheadline.bold()).lineLimit(1)
                Spacer()
                Text("应用内预览").font(.caption.weight(.medium))
            }
            HStack(alignment: .top, spacing: 4) {
                ForEach(store.icons.keys.prefix(count), id: \.self) { key in
                    LaraRecipeIcon(store: store, id: key, size: min(54, width * 0.68))
                }
            }
        }
        .foregroundStyle(.white).padding(18).frame(maxWidth: .infinity)
        .background {
            Color.indigo
                .overlay { Image("solarium").resizable().scaledToFill() }
                .overlay {
                    LinearGradient(colors: [.black.opacity(0.56), .black.opacity(0.14), .black.opacity(0.56)],
                                   startPoint: .top, endPoint: .bottom)
                }
        }
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }
}

struct LaraRecipeThemes: View {
    @ObservedObject var store: LaraRecipeStore
    @State private var importing = false
    @State private var folder = false
    @State private var exporting = false
    @State private var restoring = false
    @State private var replacing = false
    @State private var file: LaraRecipeFile?
    @State private var search = ""

    var body: some View {
        let icons = store.icons
        let keys = icons.keys.filter { search.isEmpty || $0.localizedCaseInsensitiveContains(search) }
        let count = store.columns
        List {
            if search.isEmpty {
                Section {
                    Button {
                        if store.custom != nil { replacing = true } else { openFolder() }
                    } label: { Label("导入图标文件夹", systemImage: "folder.badge.plus") }
                    .confirmationDialog("替换已导入的主题？", isPresented: $replacing, titleVisibility: .visible) {
                        Button("选新的文件夹") { openFolder() }
                    }
                    if store.custom != nil {
                        Button("恢复 Cyanide 经典主题", role: .destructive) { restoring = true }
                            .confirmationDialog("删掉已导入的主题？", isPresented: $restoring, titleVisibility: .visible) {
                                Button("删掉并恢复", role: .destructive) { store.perform { try store.restoreClassic() } }
                            }
                    }
                } footer: { Text("选一个 .theme 文件夹，或者它里面的 IconBundles 目录；换好的图标只在本页预览里显示。") }
                Section {
                    Button { folder = false; importing = true } label: { Label("导入图标设置", systemImage: "square.and.arrow.down") }
                    Button {
                        store.perform { file = LaraRecipeFile(try store.options.plist()); exporting = true }
                    } label: { Label("导出图标设置", systemImage: "square.and.arrow.up") }
                    if store.base != LaraIconOptions() {
                        Button("重置导入的设置") { store.perform { try store.save(LaraIconOptions()) } }
                    }
                } header: { Text("SnowBoard 2.0 图标设置") }
                  footer: { Text("单独读写圆角、缩放和是否显示名字；打开的脚本会盖掉这里导入的值。") }
            }
            Section("\(icons.name) · \(keys.count) 个图标") {
                if keys.isEmpty { Text("没找到「\(search)」").foregroundStyle(.secondary) }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: count), spacing: 18) {
                    ForEach(keys, id: \.self) { key in
                        LaraRecipeIcon(store: store, id: key, size: min(54, CGFloat(300 / count) * 0.66))
                            .contextMenu { Text(key); Button("复制包名") { UIPasteboard.general.string = key } }
                    }
                }.padding(.vertical, 10)
            }
        }
        .kelnelGlassPage()
        .recipePresentation(store)
        .navigationTitle("主题")
        .searchable(text: $search, prompt: "应用包名")
        .fileImporter(isPresented: $importing, allowedContentTypes: folder ? [.folder] : [.propertyList]) { result in
            Task { await store.load(result, as: folder ? .theme : .options) }
        }
        .fileExporter(isPresented: $exporting, document: file, contentType: .propertyList, defaultFilename: "IconOptions") { result in
            store.perform { _ = try result.get() }
        }
    }

    private func openFolder() { folder = true; importing = true }
}
