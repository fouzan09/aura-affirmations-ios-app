import AVFoundation
import Observation

/// Records the user reading their own affirmations. Hearing affirmations in your own
/// voice is one of the most requested features in this category.
@Observable
final class VoiceRecorder: NSObject, AVAudioRecorderDelegate, AVAudioPlayerDelegate {
    var isRecording = false
    var isPlayingBack = false
    var seconds: TimeInterval = 0
    var permissionDenied = false
    var level: Float = 0

    @ObservationIgnored private var recorder: AVAudioRecorder?
    @ObservationIgnored private var player: AVAudioPlayer?
    @ObservationIgnored private var timer: Timer?

    static var fileURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("my-voice.m4a")
    }

    static var hasRecording: Bool { FileManager.default.fileExists(atPath: fileURL.path) }

    static var recordingDuration: TimeInterval {
        guard hasRecording, let p = try? AVAudioPlayer(contentsOf: fileURL) else { return 0 }
        return p.duration
    }

    func requestPermission() async -> Bool {
        await withCheckedContinuation { cont in
            AVAudioApplication.requestRecordPermission { granted in cont.resume(returning: granted) }
        }
    }

    @MainActor
    func start() async {
        stopPlayback()
        guard await requestPermission() else { permissionDenied = true; return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetooth])
            try session.setActive(true)
            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 44100,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue,
            ]
            let r = try AVAudioRecorder(url: Self.fileURL, settings: settings)
            r.isMeteringEnabled = true
            r.delegate = self
            r.record()
            recorder = r
            isRecording = true
            seconds = 0
            let t = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
                guard let self, let r = self.recorder else { return }
                r.updateMeters()
                self.seconds = r.currentTime
                let db = r.averagePower(forChannel: 0)
                self.level = max(0, min(1, (db + 50) / 50))
            }
            RunLoop.main.add(t, forMode: .common)
            timer = t
        } catch {
            isRecording = false
        }
    }

    func stopRecording() {
        recorder?.stop()
        recorder = nil
        timer?.invalidate()
        timer = nil
        isRecording = false
        level = 0
        try? AVAudioSession.sharedInstance().setCategory(.playback)
    }

    func togglePlayback() {
        if isPlayingBack { stopPlayback(); return }
        guard Self.hasRecording else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        try? AVAudioSession.sharedInstance().setActive(true)
        player = try? AVAudioPlayer(contentsOf: Self.fileURL)
        player?.delegate = self
        player?.play()
        isPlayingBack = player != nil
    }

    func stopPlayback() {
        player?.stop()
        player = nil
        isPlayingBack = false
    }

    func deleteRecording() {
        stopPlayback()
        try? FileManager.default.removeItem(at: Self.fileURL)
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async { self.isPlayingBack = false }
    }
}
