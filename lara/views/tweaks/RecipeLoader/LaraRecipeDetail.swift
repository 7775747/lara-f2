import SwiftUI
import UniformTypeIdentifiers

struct LaraRecipeDetail: View {
    @ObservedObject var store: LaraRecipeStore
    @Environment(\.dismiss) private var dismiss
    @State private var removing = false
    @State private var file: LaraRecipeFile?
    @State private var exporting = false
    let id: String

    var body: some View {
        if let entry = store.library.entries.first(where: { $0.id == id }) {
            Form {
                LaraRecipePreview(store: store).listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
                Section {
                    Toggle("打开", isOn: Binding(get: { entry.enabled }, set: { enabled in
                        store.perform { try store.update { $0.enable(id, enabled) } }
                    })).tint(store.tint)
                } footer: { Text("\(entry.recipe.summary) 作者：\(entry.recipe.author)。") }
                Section("参数") {
                    ForEach(entry.recipe.controls) { param in
                        let value = entry.value(param)
                        control(param, value)
                        if entry.enabled && store.output[param.id] != value {
                            Label("被后面的脚本盖掉了", systemImage: "info.circle").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Button("重置参数") { store.perform { try store.update { $0.reset(id) } } }
                }
                Section {
                    Button {
                        store.perform {
                            file = LaraRecipeFile(try entry.recipe.encoded())
                            exporting = true
                        }
                    } label: { Label("导出源文件", systemImage: "square.and.arrow.up") }
                    if !entry.bundled {
                        Button("删掉这条脚本", role: .destructive) { removing = true }
                            .confirmationDialog("删掉这条脚本和它的参数？", isPresented: $removing, titleVisibility: .visible) {
                                Button("删掉", role: .destructive) {
                                    store.perform {
                                        try store.update { $0.remove(id) }
                                        dismiss()
                                    }
                                }
                            }
                    }
                } footer: { Text("脚本 v1 · \(id)") }
            }
            .navigationTitle(entry.recipe.name).navigationBarTitleDisplayMode(.inline)
            .recipePresentation(store)
            .fileExporter(isPresented: $exporting, document: file, contentType: .json, defaultFilename: id) { result in
                store.perform { _ = try result.get() }
            }
        }
    }

    private func change(_ key: LaraRecipeSetting, _ value: String) {
        store.perform { try store.update { try $0.set(id, key, value) } }
    }

    @ViewBuilder private func control(_ p: LaraRecipeParameter, _ value: String) -> some View {
        switch p.id.control {
        case .toggle:
            Toggle(p.label, isOn: Binding(get: { value == "true" }, set: { change(p.id, String($0)) }))
        case .color:
            ColorPicker(p.label, selection: Binding(get: { Color(recipeHex: value) }, set: { change(p.id, $0.recipeHex) }), supportsOpacity: false)
        case .slider(let range, let step):
            let number = Double(value) ?? range.lowerBound
            VStack {
                LabeledContent(p.label, value: number.formatted(.number.precision(.fractionLength(0...2))))
                Slider(value: Binding(get: { number }, set: { change(p.id, String($0)) }), in: range, step: step)
                    .accessibilityLabel(p.label)
            }
        }
    }
}

struct LaraRecipeEditor: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: LaraRecipeStore
    @State var source: String
    @State private var error: String?

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Text("照着这份示例改，给它起一个不重复的 ID。新加的脚本默认是关着的。").font(.subheadline).foregroundStyle(.secondary)
                TextEditor(text: $source).font(.system(.footnote, design: .monospaced))
                    .autocorrectionDisabled().textInputAutocapitalization(.never)
                    .accessibilityLabel("Tweak JSON")
                DisclosureGroup("参数写法") {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("@param:type|key|label|default").monospaced()
                            Text("开关 · dark、compact、hideLabels、grayscale、bounce（true 或 false）")
                            Text("颜色 · accent（#RRGGBB）")
                            Text("滑块 · radius（0–30）、scale（0.3–1.5）、columns（2–6）")
                        }.font(.footnote)
                    }.frame(maxHeight: 150)
                }
                if let error { Text(error).font(.footnote).foregroundStyle(.red) }
            }.padding()
            .navigationTitle("写一条脚本").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("添加") {
                        do {
                            try store.update { try $0.install(LaraRecipe(data: Data(source.utf8))) }
                            dismiss()
                        } catch { self.error = error.localizedDescription }
                    }
                }
            }
        }
    }
}
