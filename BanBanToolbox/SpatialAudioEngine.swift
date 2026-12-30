import Foundation
import AVFoundation
import Combine

/// Real-time playback DSP chain: player -> 3D environment -> reverb -> delay -> EQ -> output.
/// The environment node uses Apple's spatial renderer where the current route supports it.
final class SpatialAudioEngine: ObservableObject {
    let engine = AVAudioEngine()
    let player = AVAudioPlayerNode()
    let environment = AVAudioEnvironmentNode()
    let reverb = AVAudioUnitReverb()
    let delay = AVAudioUnitDelay()
    let eq = AVAudioUnitEQ(numberOfBands: 2)

    @Published var reverbAmount: Double = 18 {
        didSet { reverb.wetDryMix = Float(reverbAmount) }
    }
    @Published var echoAmount: Double = 0 {
        didSet { delay.wetDryMix = Float(echoAmount) }
    }
    @Published var echoTime: Double = 0.28 {
        didSet { delay.delayTime = echoTime }
    }
    @Published var stereoSpace: Double = 45 {
        didSet { updateSpatialMode() }
    }
    @Published var bass: Double = 0 {
        didSet { if eq.bands.count > 0 { eq.bands[0].gain = Float(bass) } }
    }
    @Published var treble: Double = 0 {
        didSet { if eq.bands.count > 1 { eq.bands[1].gain = Float(treble) } }
    }
    @Published private(set) var isReady = false

    init() {
        configureGraph()
    }

    private func configureGraph() {
        engine.attach(player)
        engine.attach(environment)
        engine.attach(reverb)
        engine.attach(delay)
        engine.attach(eq)

        reverb.loadFactoryPreset(.largeHall)
        reverb.wetDryMix = Float(reverbAmount)
        delay.delayTime = echoTime
        delay.feedback = 24
        delay.lowPassCutoff = 8_000
        delay.wetDryMix = Float(echoAmount)

        if eq.bands.count >= 2 {
            eq.bands[0].filterType = .lowShelf
            eq.bands[0].frequency = 110
            eq.bands[0].gain = Float(bass)
            eq.bands[0].bandwidth = 0.7
            eq.bands[1].filterType = .highShelf
            eq.bands[1].frequency = 7_000
            eq.bands[1].gain = Float(treble)
            eq.bands[1].bandwidth = 0.7
        }

        environment.renderingAlgorithm = .HRTF
        environment.distanceAttenuationParameters.maximumDistance = 100
        engine.connect(player, to: environment, format: nil)
        engine.connect(environment, to: reverb, format: nil)
        engine.connect(reverb, to: delay, format: nil)
        engine.connect(delay, to: eq, format: nil)
        engine.connect(eq, to: engine.mainMixerNode, format: nil)
        updateSpatialMode()
    }

    private func updateSpatialMode() {
        // The environment node supplies spatial rendering; the slider adjusts its wet ambience.
        // A stereo device remains physically stereo. This is virtual spatial enhancement, not discrete 4-channel output.
        environment.reverbParameters.enable = true
        environment.reverbParameters.level = Float(-20 + (stereoSpace / 100.0) * 18.0)
    }

    func play(url: URL) throws {
        stop()
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .default, options: [.allowAirPlay, .allowBluetoothA2DP])
        try session.setActive(true)
        if !engine.isRunning { try engine.start() }
        let file = try AVAudioFile(forReading: url)
        player.scheduleFile(file, at: nil)
        player.play()
        isReady = true
    }

    func pause() { player.pause() }

    func resume() throws {
        if !engine.isRunning { try engine.start() }
        player.play()
    }

    func stop() {
        player.stop()
        isReady = false
    }
}
