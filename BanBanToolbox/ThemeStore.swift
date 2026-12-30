import SwiftUI
import UniformTypeIdentifiers

struct ThemePack: Codable, Identifiable, Equatable {
    var id: String
    var name: String
    var description: String
    var accentHex: UInt
    var secondaryHex: UInt

    static let presets: [ThemePack] = [
        .init(id: "aurora", name: "极光紫", description: "柔和紫蓝，默认推荐", accentHex: 0x665CE7, secondaryHex: 0x8B70E8),
        .init(id: "ocean", name: "深海蓝", description: "清爽、安静的蓝色系", accentHex: 0x2676C8, secondaryHex: 0x43A5C7),
        .init(id: "sakura", name: "樱花粉", description: "轻盈的粉色与玫瑰色", accentHex: 0xD65D91, secondaryHex: 0xF09AAB),
        .init(id: "forest", name: "森林绿", description: "低饱和自然绿", accentHex: 0x39866A, secondaryHex: 0x79A96B),
        .init(id: "sunset", name: "落日橙", description: "温暖明亮的橙金色", accentHex: 0xD97736, secondaryHex: 0xE9AD55),
        .init(id: "mono", name: "极简灰", description: "克制的中性灰阶", accentHex: 0x626B78, secondaryHex: 0x9AA2AC)
    ]
}

extension Color {
    init(hex: UInt) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255, opacity: 1)
    }
}

enum AppTheme {
    static func pack(for id: String) -> ThemePack {
        if let raw = UserDefaults.standard.string(forKey: "importedThemePack"),
           let data = raw.data(using: .utf8),
           let imported = try? JSONDecoder().decode(ThemePack.self, from: data), imported.id == id {
            return imported
        }
        return ThemePack.presets.first(where: { $0.id == id }) ?? ThemePack.presets[0]
    }
    static func accent(for id: String) -> Color { Color(hex: pack(for: id).accentHex) }
    static func secondary(for id: String) -> Color { Color(hex: pack(for: id).secondaryHex) }
}

struct ThemePackDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data = Data()) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        self.data = data
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

struct ThemeStoreView: View {
    @AppStorage("selectedThemeID") private var selectedThemeID = "aurora"
    @AppStorage("importedThemePack") private var importedThemeJSON = ""
    @State private var showingImporter = false
    @State private var showingExporter = false
    @State private var exportDocument = ThemePackDocument()
    @State private var errorMessage: String?

    private var importedTheme: ThemePack? {
        guard let data = importedThemeJSON.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(ThemePack.self, from: data)
    }
    private var themes: [ThemePack] {
        if let importedTheme, !ThemePack.presets.contains(where: { $0.id == importedTheme.id }) { return ThemePack.presets + [importedTheme] }
        return ThemePack.presets
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 7) {
                    Text("THEME COLLECTION").font(.caption.weight(.bold)).tracking(1.8).foregroundStyle(.white.opacity(0.75))
                    Text("给工具箱换件衣服。") .font(.system(size: 27, weight: .bold, design: .rounded)).foregroundStyle(.white)
                    Text("主题仅影响界面配色，不会修改聊天记录或你的素材。") .font(.subheadline).foregroundStyle(.white.opacity(0.85))
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(22)
                .background(LinearGradient(colors: [AppTheme.accent(for: selectedThemeID), AppTheme.secondary(for: selectedThemeID)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 25))

                HStack {
                    Text("主题商店").font(.title2.bold())
                    Spacer()
                    Text("\(themes.count) 款可用").font(.caption).foregroundStyle(.secondary)
                }
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 13) {
                    ForEach(themes) { theme in
                        Button { withAnimation(.easeInOut(duration: 0.2)) { selectedThemeID = theme.id } } label: {
                            VStack(alignment: .leading, spacing: 11) {
                                HStack(spacing: 7) {
                                    Circle().fill(Color(hex: theme.accentHex)).frame(width: 31, height: 31)
                                    Circle().fill(Color(hex: theme.secondaryHex)).frame(width: 31, height: 31)
                                    Spacer(minLength: 0)
                                    if selectedThemeID == theme.id { Image(systemName: "checkmark.circle.fill").foregroundStyle(Color(hex: theme.accentHex)) }
                                }
                                Text(theme.name).font(.headline).foregroundStyle(.primary)
                                Text(theme.description).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.leading)
                                HStack(spacing: 5) {
                                    Capsule().fill(Color(hex: theme.accentHex)).frame(height: 5)
                                    Capsule().fill(Color(hex: theme.secondaryHex)).frame(height: 5)
                                }
                            }
                            .padding(15).frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 19))
                            .overlay(RoundedRectangle(cornerRadius: 19).stroke(selectedThemeID == theme.id ? Color(hex: theme.accentHex) : .clear, lineWidth: 2))
                        }.buttonStyle(.plain)
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("主题包管理").font(.title3.bold())
                    Button { showingImporter = true } label: { Label("导入 JSON 主题包", systemImage: "square.and.arrow.down") }.buttonStyle(ThemeActionButtonStyle())
                    Button {
                        let selected = themes.first(where: { $0.id == selectedThemeID }) ?? ThemePack.presets[0]
                        exportDocument = ThemePackDocument(data: (try? JSONEncoder.pretty.encode(selected)) ?? Data())
                        showingExporter = true
                    } label: { Label("导出当前主题", systemImage: "square.and.arrow.up") }.buttonStyle(ThemeActionButtonStyle())
                    if importedTheme != nil {
                        Button(role: .destructive) { importedThemeJSON = ""; if !ThemePack.presets.contains(where: { $0.id == selectedThemeID }) { selectedThemeID = "aurora" } } label: { Label("移除导入的主题", systemImage: "trash") }
                    }
                    Text("主题包是普通 JSON 文件，可分享给其他人。导入时会检查格式；主题数据只保存在本机。") .font(.caption).foregroundStyle(.secondary)
                }
                .padding(17).frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
            }.padding(18)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("主题商店")
        .fileImporter(isPresented: $showingImporter, allowedContentTypes: [.json], allowsMultipleSelection: false) { result in
            do {
                guard let url = try result.get().first else { return }
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                let data = try Data(contentsOf: url)
                let pack = try JSONDecoder().decode(ThemePack.self, from: data)
                guard !pack.id.isEmpty, !pack.name.isEmpty, pack.accentHex <= 0xFFFFFF, pack.secondaryHex <= 0xFFFFFF else { throw ThemeImportError.invalid }
                importedThemeJSON = String(decoding: try JSONEncoder().encode(pack), as: UTF8.self)
                selectedThemeID = pack.id
                errorMessage = nil
            } catch { errorMessage = "无法导入主题包，请检查 JSON 格式和颜色值。" }
        }
        .fileExporter(isPresented: $showingExporter, document: exportDocument, contentType: .json, defaultFilename: "BanBan-Theme") { result in
            if case .failure = result { errorMessage = "主题导出失败，请重试。" }
        }
        .alert("主题包", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) { Button("知道了", role: .cancel) { errorMessage = nil } } message: { Text(errorMessage ?? "") }
    }
}

private enum ThemeImportError: Error { case invalid }
private struct ThemeActionButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.frame(maxWidth: .infinity, alignment: .leading).padding(13)
            .background(Color.accentColor.opacity(configuration.isPressed ? 0.18 : 0.09), in: RoundedRectangle(cornerRadius: 13))
    }
}

private extension JSONEncoder {
    static var pretty: JSONEncoder {
        let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]; return encoder
    }
}
