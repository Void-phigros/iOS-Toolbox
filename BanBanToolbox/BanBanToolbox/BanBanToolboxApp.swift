import SwiftUI

@main
struct BanBanToolboxApp: App {
    @AppStorage("appearanceMode") private var appearanceMode = "system"
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(appearanceMode == "day" ? .light : appearanceMode == "night" ? .dark : nil)
        }
    }
}

struct ContentView: View {
    @State private var selectedTab = 0
    @AppStorage("selectedThemeID") private var selectedThemeID = "aurora"
    var body: some View {
        TabView(selection: $selectedTab) {
            HomeDashboardView(selectedTab: $selectedTab)
                .tabItem { Label("首页", systemImage: "square.grid.2x2.fill") }.tag(0)
            VirtualChatView()
                .tabItem { Label("虚拟聊天", systemImage: "bubble.left.and.bubble.right.fill") }.tag(1)
            DrawingStudioView()
                .tabItem { Label("绘图", systemImage: "paintbrush.pointed.fill") }.tag(2)
            ToolsHubView()
                .tabItem { Label("工具", systemImage: "wrench.and.screwdriver.fill") }.tag(3)
            SettingsView()
                .tabItem { Label("设置", systemImage: "gearshape.fill") }.tag(4)
        }
        .tint(AppTheme.accent(for: selectedThemeID))
    }
}

struct HomeDashboardView: View {
    @Binding var selectedTab: Int
    @AppStorage("selectedThemeID") private var selectedThemeID = "aurora"
    private let cards: [(String, String, String, Int)] = [
        ("虚拟聊天", "自定义角色、头像与聊天皮肤", "bubble.left.and.bubble.right.fill", 1),
        ("自制绘图", "画笔、橡皮、撤销与导出", "paintbrush.pointed.fill", 2),
        ("工具中心", "代码、文本、音乐与音效", "wrench.and.screwdriver.fill", 3),
        ("设备与设置", "设备信息、主题和节日倒计时", "gearshape.fill", 4)
    ]
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("BANBAN TOOLBOX").font(.caption.weight(.bold)).tracking(2.2).foregroundStyle(.white.opacity(0.75))
                        Text("把灵感，\n装进口袋。") .font(.system(size: 34, weight: .bold, design: .rounded)).foregroundStyle(.white)
                        Text("创作 · 音乐 · 效率 · 日常").font(.subheadline).foregroundStyle(.white.opacity(0.8))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).padding(24)
                    .background(LinearGradient(colors: [AppTheme.accent(for: selectedThemeID), AppTheme.secondary(for: selectedThemeID)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 28))
                    HStack { Text("快速进入").font(.title2.bold()); Spacer(); Text("YOUR WORKSPACE").font(.caption2.weight(.bold)).foregroundStyle(.secondary) }
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 13) {
                        ForEach(cards, id: \.0) { card in
                            Button { selectedTab = card.3 } label: {
                                VStack(alignment: .leading, spacing: 12) {
                                    Image(systemName: card.2).font(.system(size: 23, weight: .semibold)).foregroundStyle(.indigo)
                                    Text(card.0).font(.headline).foregroundStyle(.primary)
                                    Text(card.1).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.leading)
                                }.frame(maxWidth: .infinity, minHeight: 112, alignment: .leading).padding(16)
                                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
                            }.buttonStyle(.plain)
                        }
                    }
                    CountdownPreviewCard()
                }.padding(18)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationBarHidden(true)
        }
    }
}

struct ToolsHubView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("创作工具") {
                    NavigationLink { LocalWebToolView(title: "Code Studio Pro", resource: "CodeStudioPro") } label: { Label("代码编辑器", systemImage: "chevron.left.forwardslash.chevron.right") }
                    NavigationLink { LocalWebToolView(title: "字数统计", resource: "WordCounter") } label: { Label("TXT 字数统计", systemImage: "text.alignleft") }
                }
                Section("音乐") {
                    NavigationLink { MusicLibraryView() } label: { Label("本地音乐播放器", systemImage: "music.note.list") }
                }
                Section("系统") {
                    NavigationLink { DeviceInfoView() } label: { Label("设备检测与配置", systemImage: "iphone.gen3") }
                    NavigationLink { HolidayCountdownView() } label: { Label("节日倒计时", systemImage: "calendar.badge.clock") }
                }
            }.navigationTitle("工具中心")
        }
    }
}
