import SwiftUI
import UIKit

struct SettingsView: View {
    @AppStorage("appearanceMode") private var appearanceMode = "system"
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("界面外观", selection: $appearanceMode) {
                        Label("白天", systemImage: "sun.max.fill").tag("day")
                        Label("黑夜", systemImage: "moon.fill").tag("night")
                        Label("跟随系统", systemImage: "circle.lefthalf.filled").tag("system")
                    }.pickerStyle(.inline)
                } header: { Text("显示") } footer: { Text("白天与黑夜模式会立即生效；跟随系统将使用 iOS 当前外观。") }
                Section("个性化") {
                    NavigationLink { ThemeStoreView() } label: { Label("主题商店", systemImage: "paintpalette.fill") }
                }
                Section("设备") {
                    NavigationLink { DeviceInfoView() } label: { Label("设备检测", systemImage: "iphone.gen3") }
                    NavigationLink { HolidayCountdownView() } label: { Label("节日倒计时", systemImage: "calendar") }
                }
                Section("关于") {
                    LabeledContent("应用", value: "BanBan Toolbox")
                    LabeledContent("版本", value: "1.2.0")
                    LabeledContent("运行方式", value: "本地优先")
                }
            }.navigationTitle("设置")
        }
    }
}

struct DeviceInfoView: View {
    @State private var battery = UIDevice.current.batteryLevel
    @State private var batteryState = UIDevice.current.batteryState
    private var deviceName: String { UIDevice.current.model }
    private var machine: String {
        var systemInfo = utsname(); uname(&systemInfo)
        return withUnsafePointer(to: &systemInfo.machine) { $0.withMemoryRebound(to: CChar.self, capacity: 1) { String(cString: $0) } }
    }
    private var storageTotal: String { ByteCountFormatter.string(fromByteCount: Int64((try? URL(fileURLWithPath: NSHomeDirectory()).resourceValues(forKeys: [.volumeTotalCapacityKey]).volumeTotalCapacity) ?? 0), countStyle: .file) }
    private var storageFree: String { ByteCountFormatter.string(fromByteCount: Int64((try? URL(fileURLWithPath: NSHomeDirectory()).resourceValues(forKeys: [.volumeAvailableCapacityKey]).volumeAvailableCapacity) ?? 0), countStyle: .file) }
    var body: some View {
        List {
            Section("设备信息") {
                info("设备类型", deviceName, "ipad.and.iphone")
                info("硬件标识", machine, "cpu")
                info("系统版本", "iOS \(UIDevice.current.systemVersion)", "gear")
                info("应用版本", Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "未知", "app")
                info("屏幕", "\(Int(UIScreen.main.bounds.width * UIScreen.main.scale)) × \(Int(UIScreen.main.bounds.height * UIScreen.main.scale))", "rectangle.inset.filled")
            }
            Section("电池") {
                info("电量", battery < 0 ? "暂不可读取" : "\(Int(battery * 100))%", "battery.75percent")
                info("状态", batteryStateText, "bolt.fill")
            }
            Section("存储空间") {
                info("总容量", storageTotal, "internaldrive")
                info("可用容量", storageFree, "externaldrive")
            }
            Section { Text("设备信息由 iOS 本地接口读取，不会上传。部分硬件细节受系统隐私与权限限制，无法读取的项目不会伪造。") .font(.footnote).foregroundStyle(.secondary) }
        }
        .navigationTitle("设备检测")
        .onAppear { UIDevice.current.isBatteryMonitoringEnabled = true; refreshBattery() }
    }
    private var batteryStateText: String {
        switch batteryState { case .charging: return "充电中"; case .full: return "已充满"; case .unplugged: return "未连接电源"; default: return "未知" }
    }
    private func refreshBattery() { battery = UIDevice.current.batteryLevel; batteryState = UIDevice.current.batteryState }
    private func info(_ title: String, _ value: String, _ icon: String) -> some View {
        LabeledContent { Text(value).foregroundStyle(.secondary).multilineTextAlignment(.trailing) } label: { Label(title, systemImage: icon) }
    }
}

struct HolidayCountdownView: View {
    @AppStorage("customCountdowns") private var saved = ""
    @State private var title = ""
    @State private var date = Calendar.current.date(byAdding: .day, value: 30, to: .now) ?? .now
    private let calendarItems: [(String, Int, Int)] = [("元旦",1,1),("情人节",2,14),("国际妇女节",3,8),("劳动节",5,1),("儿童节",6,1),("万圣节",10,31),("圣诞节",12,25)]
    private var custom: [CountdownItem] { (try? JSONDecoder().decode([CountdownItem].self, from: Data(saved.utf8))) ?? [] }
    var body: some View {
        List {
            Section("常见节日") {
                ForEach(calendarItems, id: \.0) { item in
                    let target = nextDate(month: item.1, day: item.2)
                    countdownRow(item.0, target)
                }
            }
            Section("我的倒计时") {
                ForEach(custom) { item in countdownRow(item.name, item.date) }
                    .onDelete { offsets in var values = custom; values.remove(atOffsets: offsets); save(values) }
                HStack { TextField("倒计时名称", text: $title); DatePicker("日期", selection: $date, displayedComponents: .date).labelsHidden() }
                Button { guard !title.trimmingCharacters(in: .whitespaces).isEmpty else { return }; var values = custom; values.append(CountdownItem(name: title, date: date)); save(values); title = "" } label: { Label("添加倒计时", systemImage: "plus.circle.fill") }
            }
        }.navigationTitle("节日倒计时")
    }
    private func nextDate(month: Int, day: Int) -> Date {
        let calendar = Calendar.current; let now = Date(); var c = calendar.dateComponents([.year], from: now); c.month = month; c.day = day
        var result = calendar.date(from: c) ?? now
        if result < calendar.startOfDay(for: now), let next = calendar.date(byAdding: .year, value: 1, to: result) { result = next }
        return result
    }
    private func countdownRow(_ name: String, _ target: Date) -> some View {
        let days = max(0, Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: .now), to: Calendar.current.startOfDay(for: target)).day ?? 0)
        return HStack { VStack(alignment: .leading, spacing: 4) { Text(name).font(.headline); Text(target.formatted(date: .long, time: .omitted)).font(.caption).foregroundStyle(.secondary) }; Spacer(); Text(days == 0 ? "今天" : "\(days) 天").font(.title3.bold()).foregroundStyle(.indigo).monospacedDigit() }
            .padding(.vertical, 5)
    }
    private func save(_ items: [CountdownItem]) { if let data = try? JSONEncoder().encode(items) { saved = String(decoding: data, as: UTF8.self) } }
}

private struct CountdownItem: Identifiable, Codable { var id = UUID(); var name: String; var date: Date }
struct CountdownPreviewCard: View {
    var body: some View {
        NavigationLink { HolidayCountdownView() } label: {
            HStack(spacing: 14) {
                Image(systemName: "calendar.badge.clock").font(.title2).foregroundStyle(.indigo).frame(width: 48, height: 48).background(.indigo.opacity(0.12), in: RoundedRectangle(cornerRadius: 15))
                VStack(alignment: .leading, spacing: 4) { Text("节日倒计时").font(.headline).foregroundStyle(.primary); Text("把期待的日子标记下来").font(.caption).foregroundStyle(.secondary) }
                Spacer(); Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.tertiary)
            }.padding(16).background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
        }.buttonStyle(.plain)
    }
}
