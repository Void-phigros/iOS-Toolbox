import SwiftUI
import PhotosUI

private struct ChatMessage: Identifiable, Codable { var id = UUID(); var text: String; var isMain: Bool; var time = Date() }

struct VirtualChatView: View {
    @AppStorage("chatMainName") private var mainName = "我"
    @AppStorage("chatOtherName") private var otherName = "予安"
    @AppStorage("chatMessages") private var storedMessages = ""
    @AppStorage("mainAvatarData") private var mainAvatarData = ""
    @AppStorage("otherAvatarData") private var otherAvatarData = ""
    @AppStorage("chatBackgroundData") private var chatBackgroundData = ""
    @AppStorage("avatarFrameData") private var avatarFrameData = ""
    @AppStorage("selectedThemeID") private var selectedThemeID = "aurora"
    @State private var draft = ""
    @State private var isMain = true
    @State private var showSettings = false
    @State private var mainPhoto: PhotosPickerItem?
    @State private var otherPhoto: PhotosPickerItem?
    @State private var bubblePhoto: PhotosPickerItem?
    @State private var framePhoto: PhotosPickerItem?
    private var messages: [ChatMessage] { (try? JSONDecoder().decode([ChatMessage].self, from: Data(storedMessages.utf8))) ?? [] }
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    avatar(isMain: false, size: 42)
                    VStack(alignment: .leading, spacing: 2) { Text(otherName).font(.headline); Text("虚拟对话 · 本地保存").font(.caption).foregroundStyle(.secondary) }
                    Spacer()
                    Button { showSettings = true } label: { Image(systemName: "slider.horizontal.3").font(.title3).padding(10).background(.thinMaterial, in: Circle()) }
                }.padding()
                Divider()
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 15) {
                            Text("今天").font(.caption2).foregroundStyle(.secondary).padding(.horizontal, 12).padding(.vertical, 6).background(.quaternary, in: Capsule())
                            ForEach(messages) { message in messageBubble(message).id(message.id) }
                        }.padding(16)
                    }
                    .background {
                        if let data = Data(base64Encoded: chatBackgroundData), let image = UIImage(data: data) {
                            Image(uiImage: image).resizable().scaledToFill().opacity(0.24).clipped()
                        }
                    }
                    .onChange(of: messages.count) { _ in if let last = messages.last { withAnimation { proxy.scrollTo(last.id, anchor: .bottom) } } }
                }
                composer
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("虚拟聊天").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("编辑角色") { showSettings = true } } }
            .sheet(isPresented: $showSettings) { chatSettings }
            .onChange(of: mainPhoto) { item in loadPhoto(item, into: $mainAvatarData) }
            .onChange(of: otherPhoto) { item in loadPhoto(item, into: $otherAvatarData) }
            .onChange(of: bubblePhoto) { item in loadPhoto(item, into: $chatBackgroundData) }
            .onChange(of: framePhoto) { item in loadPhoto(item, into: $avatarFrameData, preserveAlpha: true) }
        }
    }
    private var composer: some View {
        VStack(spacing: 9) {
            HStack {
                Picker("发送身份", selection: $isMain) { Text(mainName).tag(true); Text(otherName).tag(false) }.pickerStyle(.segmented)
                Button { isMain.toggle() } label: { Image(systemName: "arrow.left.arrow.right") }.padding(.leading, 4)
            }
            HStack(alignment: .bottom, spacing: 10) {
                TextField("输入消息…", text: $draft, axis: .vertical).lineLimit(1...4).padding(12).background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 20))
                Button(action: send) { Image(systemName: "arrow.up").font(.headline).foregroundStyle(.white).frame(width: 44, height: 44).background(AppTheme.accent(for: selectedThemeID), in: Circle()) }.disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }.padding().background(.ultraThinMaterial)
    }
    @ViewBuilder private func messageBubble(_ message: ChatMessage) -> some View {
        HStack(alignment: .bottom, spacing: 8) {
            if !message.isMain { avatar(isMain: false, size: 32) }
            if message.isMain { Spacer(minLength: 42) }
            Text(message.text).font(.body).padding(.horizontal, 14).padding(.vertical, 10)
                .foregroundStyle(message.isMain ? .white : .primary)
                .background(message.isMain ? AppTheme.accent(for: selectedThemeID) : Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            if message.isMain { avatar(isMain: true, size: 32) } else { Spacer(minLength: 42) }
        }
        .contextMenu { Button(role: .destructive) { delete(message) } label: { Label("删除消息", systemImage: "trash") } }
    }
    private func avatar(isMain: Bool, size: CGFloat) -> some View {
        let encoded = isMain ? mainAvatarData : otherAvatarData
        return Group {
            if let data = Data(base64Encoded: encoded), let image = UIImage(data: data) { Image(uiImage: image).resizable().scaledToFill() }
            else { Image(systemName: isMain ? "person.fill" : "person.crop.circle.fill").resizable().scaledToFit().padding(size * 0.22).foregroundStyle(.indigo).background(.indigo.opacity(0.12)) }
        }.frame(width: size, height: size).clipShape(Circle())
            .overlay {
                if let data = Data(base64Encoded: avatarFrameData), let frame = UIImage(data: data) {
                    Image(uiImage: frame).resizable().scaledToFill().frame(width: size + 10, height: size + 10).allowsHitTesting(false)
                } else { Circle().stroke(.white.opacity(0.9), lineWidth: 2) }
            }
    }
    private var chatSettings: some View {
        NavigationStack {
            Form {
                Section("角色名称") { TextField("主控名称", text: $mainName); TextField("另一位角色", text: $otherName) }
                Section("头像") {
                    HStack { avatar(isMain: true, size: 48); PhotosPicker(selection: $mainPhoto, matching: .images) { Label("更换主控头像", systemImage: "photo") } }
                    HStack { avatar(isMain: false, size: 48); PhotosPicker(selection: $otherPhoto, matching: .images) { Label("更换角色头像", systemImage: "photo") } }
                }
                Section("聊天外观") {
                    PhotosPicker(selection: $bubblePhoto, matching: .images) { Label("导入自定义聊天背景", systemImage: "photo.badge.plus") }
                    if !chatBackgroundData.isEmpty { Button("移除聊天背景", role: .destructive) { chatBackgroundData = "" } }
                    PhotosPicker(selection: $framePhoto, matching: .images) { Label("导入自定义头像框 PNG", systemImage: "person.crop.square.badge.plus") }
                    if !avatarFrameData.isEmpty { Button("恢复默认头像框", role: .destructive) { avatarFrameData = "" } }
                    Text("支持导入图片作为聊天背景，也支持透明 PNG 头像框。聊天记录与素材保存在本机。") .font(.caption).foregroundStyle(.secondary)
                }
                Section { Button("清空全部聊天记录", role: .destructive) { storedMessages = "" } }
            }.navigationTitle("聊天设置").toolbar { ToolbarItem(placement: .confirmationAction) { Button("完成") { showSettings = false } } }
        }
    }
    private func send() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines); guard !text.isEmpty else { return }
        var values = messages; values.append(ChatMessage(text: text, isMain: isMain))
        if let data = try? JSONEncoder().encode(values) { storedMessages = String(decoding: data, as: UTF8.self) }; draft = ""
    }
    private func delete(_ message: ChatMessage) { var values = messages; values.removeAll { $0.id == message.id }; if let data = try? JSONEncoder().encode(values) { storedMessages = String(decoding: data, as: UTF8.self) } }
    private func loadPhoto(_ item: PhotosPickerItem?, into binding: Binding<String>, preserveAlpha: Bool = false) {
        item?.loadTransferable(type: Data.self) { result in
            guard case .success(let data?) = result, let image = UIImage(data: data) else { return }
            let maxSide: CGFloat = preserveAlpha ? 560 : 1000
            let ratio = min(1, maxSide / max(image.size.width, image.size.height))
            let size = CGSize(width: image.size.width * ratio, height: image.size.height * ratio)
            let renderer = UIGraphicsImageRenderer(size: size)
            let resized = renderer.image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
            let compact = preserveAlpha ? resized.pngData() : resized.jpegData(compressionQuality: 0.78)
            guard let compact else { return }
            DispatchQueue.main.async { binding.wrappedValue = compact.base64EncodedString() }
        }
    }
}
