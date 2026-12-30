import SwiftUI
import AVFoundation
import UniformTypeIdentifiers

struct MusicLibraryView: View {
    @State private var tracks: [LocalTrack] = []
    @State private var currentTrackID: UUID?
    @State private var isPlaying = false
    @State private var showingImporter = false
    @State private var showingEffects = false
    @State private var status = "导入你拥有或有权使用的音频文件"
    @StateObject private var audio = SpatialAudioEngine()

    private var currentTrack: LocalTrack? { tracks.first { $0.id == currentTrackID } }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                VStack(spacing: 12) {
                    ZStack {
                        Circle().fill(.indigo.opacity(0.10)).frame(width: 116, height: 116)
                        Image(systemName: "waveform")
                            .font(.system(size: 48, weight: .light))
                            .foregroundStyle(.indigo)
                    }
                    Text(currentTrack?.name ?? "尚未选择歌曲")
                        .font(.headline).lineLimit(2).multilineTextAlignment(.center)
                    Text(status).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    HStack(spacing: 34) {
                        Button { previousTrack() } label: { Image(systemName: "backward.end.fill").font(.title2) }
                        Button { togglePlayback() } label: {
                            Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill").font(.system(size: 58))
                        }.disabled(currentTrack == nil)
                        Button { nextTrack() } label: { Image(systemName: "forward.end.fill").font(.title2) }
                    }
                    .buttonStyle(.plain).tint(.indigo)
                    Button { showingEffects = true } label: {
                        Label("空间音效", systemImage: "slider.horizontal.3")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 18).padding(.vertical, 10)
                            .background(.indigo.opacity(0.12), in: Capsule())
                    }
                }
                .frame(maxWidth: .infinity).padding(20)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 26))

                HStack {
                    Text("本地曲库").font(.title3.bold())
                    Spacer()
                    Text("\(tracks.count) 首").foregroundStyle(.secondary)
                }
                if tracks.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "music.note").font(.system(size: 38)).foregroundStyle(.secondary)
                        Text("曲库还是空的").font(.headline)
                        Text("点击右上角的导入按钮，添加本机音频。")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }.frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(tracks) { track in
                            Button { play(track) } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: currentTrackID == track.id ? "waveform" : "music.note")
                                        .foregroundStyle(.indigo).frame(width: 28)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(track.name).foregroundStyle(.primary).lineLimit(1)
                                        Text(track.fileType.uppercased()).font(.caption2).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if currentTrackID == track.id && isPlaying {
                                        Image(systemName: "speaker.wave.2.fill").foregroundStyle(.indigo)
                                    }
                                }
                            }
                        }.onDelete(perform: deleteTracks)
                    }.listStyle(.plain)
                }
            }
            .padding()
            .navigationTitle("音乐播放器")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showingImporter = true } label: { Label("导入", systemImage: "plus") }
                }
            }
            .fileImporter(isPresented: $showingImporter,
                          allowedContentTypes: [.audio, .mp3, .mpeg4Audio, .wav, .aiff],
                          allowsMultipleSelection: true, onCompletion: importFiles)
            .sheet(isPresented: $showingEffects) { SpatialEffectsView(audio: audio) }
        }
    }

    private func importFiles(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            var added = 0
            for url in urls {
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                do {
                    let destination = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                        .appendingPathComponent(url.lastPathComponent)
                    if !FileManager.default.fileExists(atPath: destination.path) {
                        try FileManager.default.copyItem(at: url, to: destination)
                    }
                    if !tracks.contains(where: { $0.url == destination }) {
                        tracks.append(LocalTrack(name: destination.deletingPathExtension().lastPathComponent,
                                                 url: destination, fileType: destination.pathExtension))
                        added += 1
                    }
                } catch { status = "导入失败：\(error.localizedDescription)" }
            }
            status = added > 0 ? "已导入 \(added) 个音频文件" : status
        case .failure(let error): status = "文件选择失败：\(error.localizedDescription)"
        }
    }

    private func play(_ track: LocalTrack) {
        do {
            try audio.play(url: track.url)
            currentTrackID = track.id
            isPlaying = true
            status = "正在播放 · 空间音效实时处理"
        } catch { status = "无法播放：\(error.localizedDescription)" }
    }

    private func togglePlayback() {
        guard currentTrack != nil else { return }
        do {
            if isPlaying { audio.pause() } else { try audio.resume() }
            isPlaying.toggle()
        } catch { status = "音频引擎启动失败：\(error.localizedDescription)" }
    }

    private func previousTrack() {
        guard let index = tracks.firstIndex(where: { $0.id == currentTrackID }), !tracks.isEmpty else { return }
        play(tracks[(index - 1 + tracks.count) % tracks.count])
    }
    private func nextTrack() {
        guard let index = tracks.firstIndex(where: { $0.id == currentTrackID }), !tracks.isEmpty else { return }
        play(tracks[(index + 1) % tracks.count])
    }
    private func deleteTracks(at offsets: IndexSet) {
        for index in offsets {
            if tracks[index].id == currentTrackID {
                audio.stop(); currentTrackID = nil; isPlaying = false
            }
            try? FileManager.default.removeItem(at: tracks[index].url)
        }
        tracks.remove(atOffsets: offsets)
    }
}

private struct SpatialEffectsView: View {
    @ObservedObject var audio: SpatialAudioEngine
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    effectSlider("空间氛围", value: $audio.stereoSpace, range: 0...100, suffix: "%")
                    Text("调节虚拟空间渲染的环境感。耳机上更容易感受到空间定位；普通扬声器仍受设备实际声道数量限制。")
                        .font(.caption).foregroundStyle(.secondary)
                } header: { Label("空间音场", systemImage: "dot.radiowaves.left.and.right") }

                Section {
                    effectSlider("混响强度", value: $audio.reverbAmount, range: 0...100, suffix: "%")
                    effectSlider("回声强度", value: $audio.echoAmount, range: 0...70, suffix: "%")
                    effectSlider("回声间隔", value: $audio.echoTime, range: 0.08...0.8, suffix: " 秒", decimals: 2)
                } header: { Label("环境效果", systemImage: "waveform.path") }

                Section {
                    effectSlider("低音", value: $audio.bass, range: -12...12, suffix: " dB", decimals: 1)
                    effectSlider("高音", value: $audio.treble, range: -12...12, suffix: " dB", decimals: 1)
                } header: { Label("均衡器", systemImage: "slider.horizontal.3") }

                Section {
                    Button("恢复默认音效") {
                        audio.stereoSpace = 45
                        audio.reverbAmount = 18
                        audio.echoAmount = 0
                        audio.echoTime = 0.28
                        audio.bass = 0
                        audio.treble = 0
                    }
                }
                Section {
                    Text("说明：本模块使用 AVAudioEngine、HRTF 空间渲染、混响、延迟回声和双段均衡器实时处理音频。‘四通道’在普通 iPad 内置扬声器上属于虚拟空间扩展，不代表输出四路独立物理声道。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("空间音效工作室")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("完成") { dismiss() } } }
        }
    }

    @ViewBuilder
    private func effectSlider(_ title: String, value: Binding<Double>, range: ClosedRange<Double>, suffix: String, decimals: Int = 0) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(title)
                Spacer()
                Text(String(format: decimals == 0 ? "%.0f%@" : "%.2f%@", value.wrappedValue, suffix))
                    .monospacedDigit().foregroundStyle(.secondary)
            }
            Slider(value: value, in: range)
        }.padding(.vertical, 3)
    }
}

struct LocalTrack: Identifiable, Equatable {
    let id = UUID()
    let name: String
    let url: URL
    let fileType: String
}
