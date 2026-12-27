import AVFoundation
import MediaPlayer
import Observation

/// Mixes a looping affirmation voice track (text-to-speech or the user's own recording)
/// under a procedural soundscape. Supports layered voices, live volume control,
/// sleep timer with fade-out, background playback and lock-screen controls.
@Observable
final class SubliminalPlayer {
    var isPlaying = false
    var isPreparing = false
    var elapsed: TimeInterval = 0
    var duration: TimeInterval = 0   // 0 = infinite
    var errorMessage: String?
    var title = "Subliminal"

    /// Called with the number of seconds listened when a session ends.
    @ObservationIgnored var onSessionEnded: ((TimeInterval) -> Void)?

    private let engine = AVAudioEngine()
    @ObservationIgnored private var voiceNodes: [AVAudioPlayerNode] = []
    @ObservationIgnored private var sourceNode: AVAudioSourceNode?
    private let generator = SoundGenerator()
    @ObservationIgnored private var synthesizer: AVSpeechSynthesizer?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var remoteConfigured = false

    var remaining: TimeInterval { duration > 0 ? max(0, duration - elapsed) : 0 }

    // MARK: - Control

    @MainActor
    func start(script: [String], settings: StudioSettings, voiceIdentifier: String?, title: String) async {
        stop()
        guard !isPreparing else { return }
        errorMessage = nil
        isPreparing = true
        self.title = title
        defer { isPreparing = false }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [])
            try session.setActive(true)
        } catch {
            errorMessage = "Couldn't start audio: \(error.localizedDescription)"
            return
        }

        var voice: AVAudioPCMBuffer?
        if settings.useRecording, VoiceRecorder.hasRecording {
            voice = AudioUtils.load(url: VoiceRecorder.fileURL)
        } else if !script.isEmpty {
            // Sentences separated by pauses; ellipses give the TTS engine natural breaks.
            let text = script.joined(separator: " ... ")
            voice = await renderSpeech(text: text, voiceIdentifier: voiceIdentifier, rate: settings.rate, pitch: settings.pitch)
        }
        if let v = voice { voice = AudioUtils.appendSilence(v, seconds: 1.2) }

        if voice == nil && settings.soundscape == .silence {
            errorMessage = "Nothing to play. Add some affirmations or choose a soundscape."
            return
        }

        buildGraph(voice: voice, settings: settings)
        do {
            engine.prepare()
            try engine.start()
        } catch {
            errorMessage = "Audio engine failed: \(error.localizedDescription)"
            teardownGraph()
            return
        }
        voiceNodes.forEach { $0.play() }

        engine.mainMixerNode.outputVolume = 1
        elapsed = 0
        duration = settings.durationMinutes > 0 ? TimeInterval(settings.durationMinutes * 60) : 0
        isPlaying = true
        startTimer()
        updateNowPlaying()
        configureRemoteCommands()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        synthesizer?.stopSpeaking(at: .immediate)
        let listened = elapsed
        let wasPlaying = isPlaying
        teardownGraph()
        isPlaying = false
        elapsed = 0
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        if wasPlaying { onSessionEnded?(listened) }
    }

    // Live adjustments
    func setVoiceVolume(_ v: Float) { voiceNodes.forEach { $0.volume = v } }
    func setBedVolume(_ v: Float) { generator.volume = v }
    func setSoundscape(_ s: Soundscape) { generator.kind = s }
    func setBrainwave(_ b: Brainwave) { generator.beat = b.beat; generator.carrier = Self.carrier(for: b) }

    private static func carrier(for b: Brainwave) -> Double {
        switch b {
        case .delta, .theta: 136.1 // "OM" frequency, deep & soothing
        case .alpha: 200
        case .beta, .gamma: 250
        }
    }

    // MARK: - Graph

    private func buildGraph(voice: AVAudioPCMBuffer?, settings: StudioSettings) {
        let mixer = engine.mainMixerNode
        var sr = engine.outputNode.outputFormat(forBus: 0).sampleRate
        if sr <= 0 { sr = 44100 }

        generator.sampleRate = sr
        generator.kind = settings.soundscape
        generator.volume = settings.bedVolume
        setBrainwave(settings.brainwave)

        if let stereo = AVAudioFormat(standardFormatWithSampleRate: sr, channels: 2) {
            let node = Self.makeSourceNode(generator: generator, format: stereo)
            engine.attach(node)
            engine.connect(node, to: mixer, format: stereo)
            sourceNode = node
        }

        guard let voice else { return }
        let layers = max(1, min(3, settings.layers))
        let pans: [Float] = layers == 1 ? [0] : (layers == 2 ? [-0.5, 0.5] : [-0.7, 0.7, 0])
        for i in 0..<layers {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: mixer, format: voice.format)
            node.volume = settings.voiceVolume
            node.pan = pans[i]
            // Offset each layer so the voices overlap like a classic layered subliminal.
            let offset = AVAudioFrameCount(Double(voice.frameLength) * Double(i) / Double(layers))
            if offset > 0, let silence = AudioUtils.silence(format: voice.format, frames: offset) {
                node.scheduleBuffer(silence, completionHandler: nil)
            }
            node.scheduleBuffer(voice, at: nil, options: .loops, completionHandler: nil)
            voiceNodes.append(node)
        }
    }

    private func teardownGraph() {
        voiceNodes.forEach { $0.stop() }
        engine.stop()
        voiceNodes.forEach { engine.detach($0) }
        voiceNodes.removeAll()
        if let s = sourceNode { engine.detach(s) }
        sourceNode = nil
    }

    /// Static + nonisolated so the render closure never inherits main-actor isolation.
    private static func makeSourceNode(generator: SoundGenerator, format: AVAudioFormat) -> AVAudioSourceNode {
        AVAudioSourceNode(format: format) { _, _, frameCount, audioBufferList in
            generator.render(frameCount: Int(frameCount), buffers: UnsafeMutableAudioBufferListPointer(audioBufferList))
            return noErr
        }
    }

    // MARK: - Speech rendering

    private func renderSpeech(text: String, voiceIdentifier: String?, rate: Float, pitch: Float) async -> AVAudioPCMBuffer? {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voiceIdentifier.flatMap { AVSpeechSynthesisVoice(identifier: $0) }
            ?? AVSpeechSynthesisVoice(language: AVSpeechSynthesisVoice.currentLanguageCode())
        utterance.rate = max(AVSpeechUtteranceMinimumSpeechRate, min(AVSpeechUtteranceMaximumSpeechRate, rate))
        utterance.pitchMultiplier = pitch
        let synth = AVSpeechSynthesizer()
        synthesizer = synth
        return await Self.collect(synth: synth, utterance: utterance)
    }

    private static func collect(synth: AVSpeechSynthesizer, utterance: AVSpeechUtterance) async -> AVAudioPCMBuffer? {
        let box = CollectorBox()
        return await withCheckedContinuation { (cont: CheckedContinuation<AVAudioPCMBuffer?, Never>) in
            box.continuation = cont
            synth.write(utterance) { buffer in
                guard let pcm = buffer as? AVAudioPCMBuffer else { return }
                if pcm.frameLength == 0 {
                    box.finish()
                } else if let converted = AudioUtils.toFloatMono(pcm) {
                    box.append(converted)
                }
            }
            // Safety net: some voices never deliver the final empty buffer.
            DispatchQueue.global().asyncAfter(deadline: .now() + 45) { box.finish() }
        }
    }

    // MARK: - Timer

    private func startTimer() {
        timer?.invalidate()
        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func tick() {
        guard isPlaying else { return }
        elapsed += 1
        if duration > 0 {
            let left = duration - elapsed
            if left <= 0 { stop(); return }
            if left < 12 { engine.mainMixerNode.outputVolume = Float(left / 12) }
        }
        if Int(elapsed) % 15 == 0 { updateNowPlaying() }
    }

    // MARK: - Lock screen

    private func updateNowPlaying() {
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: title,
            MPMediaItemPropertyArtist: "Aura",
            MPNowPlayingInfoPropertyElapsedPlaybackTime: elapsed,
            MPNowPlayingInfoPropertyPlaybackRate: 1.0,
        ]
        if duration > 0 { info[MPMediaItemPropertyPlaybackDuration] = duration }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    private func configureRemoteCommands() {
        guard !remoteConfigured else { return }
        remoteConfigured = true
        let center = MPRemoteCommandCenter.shared()
        center.pauseCommand.addTarget { [weak self] _ in
            self?.stop()
            return .success
        }
        center.stopCommand.addTarget { [weak self] _ in
            self?.stop()
            return .success
        }
        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            self?.stop()
            return .success
        }
    }
}

/// Thread-safe accumulator for speech buffers.
private final class CollectorBox: @unchecked Sendable {
    private let lock = NSLock()
    private var buffers: [AVAudioPCMBuffer] = []
    private var done = false
    var continuation: CheckedContinuation<AVAudioPCMBuffer?, Never>?

    func append(_ b: AVAudioPCMBuffer) {
        lock.lock(); defer { lock.unlock() }
        if !done { buffers.append(b) }
    }

    func finish() {
        lock.lock()
        guard !done else { lock.unlock(); return }
        done = true
        let result = AudioUtils.concatenate(buffers)
        let cont = continuation
        continuation = nil
        lock.unlock()
        cont?.resume(returning: result)
    }
}

enum AudioUtils {
    static func toFloatMono(_ buffer: AVAudioPCMBuffer) -> AVAudioPCMBuffer? {
        guard let target = AVAudioFormat(standardFormatWithSampleRate: buffer.format.sampleRate, channels: 1),
              let converter = AVAudioConverter(from: buffer.format, to: target),
              let out = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: buffer.frameLength) else { return nil }
        converter.downmix = true
        do {
            try converter.convert(to: out, from: buffer)
            return out
        } catch {
            return nil
        }
    }

    static func concatenate(_ buffers: [AVAudioPCMBuffer]) -> AVAudioPCMBuffer? {
        guard let first = buffers.first else { return nil }
        let format = first.format
        let total = buffers.reduce(AVAudioFrameCount(0)) { $0 + $1.frameLength }
        guard total > 0,
              let out = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: total),
              let dst = out.floatChannelData?[0] else { return nil }
        var offset = 0
        for b in buffers where b.format == format {
            guard let src = b.floatChannelData?[0] else { continue }
            dst.advanced(by: offset).update(from: src, count: Int(b.frameLength))
            offset += Int(b.frameLength)
        }
        out.frameLength = AVAudioFrameCount(offset)
        return out
    }

    static func silence(format: AVAudioFormat, frames: AVAudioFrameCount) -> AVAudioPCMBuffer? {
        guard let b = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames) else { return nil }
        b.frameLength = frames
        if let data = b.floatChannelData {
            for ch in 0..<Int(format.channelCount) {
                data[ch].update(repeating: 0, count: Int(frames))
            }
        }
        return b
    }

    static func appendSilence(_ buffer: AVAudioPCMBuffer, seconds: Double) -> AVAudioPCMBuffer {
        let extra = AVAudioFrameCount(seconds * buffer.format.sampleRate)
        guard let s = silence(format: buffer.format, frames: extra),
              let joined = concatenate([buffer, s]) else { return buffer }
        return joined
    }

    static func load(url: URL) -> AVAudioPCMBuffer? {
        guard let file = try? AVAudioFile(forReading: url),
              let buf = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)) else { return nil }
        do {
            try file.read(into: buf)
        } catch {
            return nil
        }
        return toFloatMono(buf)
    }
}
