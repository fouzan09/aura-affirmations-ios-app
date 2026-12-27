import SwiftUI

struct StudioView: View {
    @Environment(AppStore.self) private var store
    @Environment(SubliminalPlayer.self) private var player

    @State private var showRecorder = false
    @State private var showVisual = false
    @State private var showScript = false
    @State private var showScience = false
    @State private var pulse = false
    @State private var startedWith: StudioSettings?

    private var settings: StudioSettings { store.data.studio }

    private func bind<T>(_ keyPath: WritableKeyPath<StudioSettings, T>) -> Binding<T> {
        Binding(get: { store.data.studio[keyPath: keyPath] }, set: { store.data.studio[keyPath: keyPath] = $0 })
    }

    private var script: [String] { store.script(for: settings) }

    private var needsRestart: Bool {
        guard player.isPlaying, let s = startedWith else { return false }
        return s.source != settings.source || s.category != settings.category || s.layers != settings.layers
            || s.rate != settings.rate || s.useRecording != settings.useRecording || s.pitch != settings.pitch
    }

    var body: some View {
        NavigationStack {
            ZStack {
                CosmicBackground(tint: settings.source == .category ? settings.category?.colors : nil)
                ScrollView {
                    VStack(spacing: 18) {
                        hero
                        presets
                        scriptSection
                        voiceSection
                        soundSection
                        timerSection
                        visualAndScience
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 30)
                }
            }
            .navigationTitle("Subliminal Studio")
            .sheet(isPresented: $showRecorder) { RecordVoiceView(script: script) }
            .sheet(isPresented: $showScience) { ScienceView() }
            .fullScreenCover(isPresented: $showVisual) { VisualSubliminalView(script: script) }
        }
    }

    // MARK: Hero

    private var hero: some View {
        VStack(spacing: 16) {
            ZStack {
                ForEach(0..<3) { i in
                    Circle()
                        .stroke(Theme.glow, lineWidth: 2)
                        .frame(width: 150, height: 150)
                        .scaleEffect(player.isPlaying && pulse ? 1.0 + CGFloat(i + 1) * 0.22 : 1)
                        .opacity(player.isPlaying ? (pulse ? 0 : 0.6) : 0)
                        .animation(player.isPlaying ? .easeOut(duration: 3).repeatForever(autoreverses: false).delay(Double(i) * 0.9) : .default, value: pulse)
                }
                Button {
                    toggle()
                } label: {
                    ZStack {
                        Circle().fill(Theme.glow).frame(width: 140, height: 140)
                            .shadow(color: Theme.pink.opacity(0.6), radius: 30)
                        if player.isPreparing {
                            ProgressView().tint(.white).scaleEffect(1.6)
                        } else {
                            Image(systemName: player.isPlaying ? "stop.fill" : "play.fill")
                                .font(.system(size: 50, weight: .bold))
                                .foregroundStyle(.white)
                                .offset(x: player.isPlaying ? 0 : 4)
                        }
                    }
                }
                .disabled(player.isPreparing)
                .sensoryFeedback(.impact(weight: .heavy), trigger: player.isPlaying)
            }
            .frame(height: 230)
            .onChange(of: player.isPlaying) { _, playing in pulse = playing }

            if player.isPlaying {
                Text(player.duration > 0 ? "\(formatTime(player.remaining)) remaining" : "Looping · \(formatTime(player.elapsed))")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(.white)
                Text("🎧 Headphones recommended\(settings.soundscape == .binaural ? " (required for binaural beats)" : "")")
                    .font(.caption).foregroundStyle(.white.opacity(0.6))
            } else if player.isPreparing {
                Text("Weaving your affirmations into audio…").font(.subheadline).foregroundStyle(.white.opacity(0.7))
            } else {
                Text("\(script.count) affirmations · \(settings.soundscape.title)\(settings.soundscape == .binaural ? " \(settings.brainwave.title)" : "") · \(settings.durationMinutes == 0 ? "∞" : "\(settings.durationMinutes) min")")
                    .font(.subheadline).foregroundStyle(.white.opacity(0.7))
            }
            if needsRestart {
                Button("Restart to apply changes") { Task { await restart() } }
                    .buttonStyle(SoftButtonStyle())
            }
            if let err = player.errorMessage {
                Text(err).font(.footnote).foregroundStyle(.orange).multilineTextAlignment(.center)
            }
        }
        .padding(.top, 8)
    }

    private func toggle() {
        if player.isPlaying { player.stop() } else { Task { await restart() } }
    }

    private func restart() async {
        startedWith = settings
        let title: String
        switch settings.source {
        case .everything: title = "My Goals Subliminal"
        case .favorites: title = "Favorites Subliminal"
        case .mine: title = "My Words Subliminal"
        case .category: title = "\((settings.category ?? .confidence).shortTitle) Subliminal"
        }
        await player.start(script: script, settings: settings, voiceIdentifier: store.data.voiceIdentifier, title: title)
    }

    // MARK: Presets

    private struct Preset: Identifiable {
        let id: String
        let name: String
        let icon: String
        let apply: (inout StudioSettings) -> Void
    }

    private var presetList: [Preset] {
        [
            Preset(id: "sleep", name: "Sleep", icon: "moon.zzz.fill") {
                $0.soundscape = .binaural; $0.brainwave = .delta; $0.voiceMode = .subliminal; $0.voiceVolume = 0.04
                $0.bedVolume = 0.45; $0.durationMinutes = 45; $0.rate = 0.42; $0.layers = 1
            },
            Preset(id: "morning", name: "Morning", icon: "sunrise.fill") {
                $0.soundscape = .pinkNoise; $0.voiceMode = .audible; $0.voiceVolume = 0.8
                $0.bedVolume = 0.25; $0.durationMinutes = 10; $0.rate = 0.48; $0.layers = 1
            },
            Preset(id: "focus", name: "Focus", icon: "brain.head.profile") {
                $0.soundscape = .binaural; $0.brainwave = .beta; $0.voiceMode = .subliminal; $0.voiceVolume = 0.05
                $0.bedVolume = 0.4; $0.durationMinutes = 45; $0.rate = 0.5; $0.layers = 2
            },
            Preset(id: "manifest", name: "Manifest", icon: "sparkles") {
                $0.soundscape = .binaural; $0.brainwave = .theta; $0.voiceMode = .whisper; $0.voiceVolume = 0.2
                $0.bedVolume = 0.5; $0.durationMinutes = 20; $0.rate = 0.45; $0.layers = 3
            },
            Preset(id: "calm", name: "Calm", icon: "water.waves") {
                $0.soundscape = .ocean; $0.voiceMode = .whisper; $0.voiceVolume = 0.18
                $0.bedVolume = 0.6; $0.durationMinutes = 15; $0.rate = 0.42; $0.layers = 1
            },
        ]
    }

    private var presets: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(presetList) { p in
                    Button {
                        var s = store.data.studio
                        p.apply(&s)
                        store.data.studio = s
                        applyLive()
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: p.icon).font(.title3)
                            Text(p.name).font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(.white)
                        .frame(width: 78, height: 70)
                        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
                    }
                }
            }
        }
    }

    private func applyLive() {
        guard player.isPlaying else { return }
        player.setSoundscape(settings.soundscape)
        player.setBrainwave(settings.brainwave)
        player.setBedVolume(settings.bedVolume)
        player.setVoiceVolume(settings.voiceVolume)
    }

    // MARK: Script

    private var scriptSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(text: "Affirmations", icon: "text.quote")
            Picker("Source", selection: bind(\.source)) {
                ForEach(ScriptSource.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            if settings.source == .category {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(GoalCategory.allCases) { c in
                            Button { store.data.studio.category = c } label: {
                                CategoryChip(category: c, selected: (settings.category ?? .confidence) == c)
                            }
                        }
                    }
                }
            }
            DisclosureGroup(isExpanded: $showScript) {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(script.prefix(40).enumerated()), id: \.offset) { _, line in
                        Text("• \(line)").font(.subheadline).foregroundStyle(.white.opacity(0.8))
                    }
                    if script.count > 40 { Text("+ \(script.count - 40) more").font(.caption).foregroundStyle(.secondary) }
                    if script.isEmpty { Text("No affirmations in this selection yet.").font(.subheadline).foregroundStyle(.orange) }
                }
                .padding(.top, 6)
            } label: {
                Text("Preview script (\(script.count))").font(.subheadline.weight(.semibold))
            }
            .tint(.white)
        }
        .foregroundStyle(.white)
        .glassCard()
    }

    // MARK: Voice

    private var voiceSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionTitle(text: "Voice", icon: "person.wave.2.fill")
            Picker("Voice source", selection: bind(\.useRecording)) {
                Text("AI voice").tag(false)
                Text("My own voice").tag(true)
            }
            .pickerStyle(.segmented)

            if settings.useRecording {
                HStack {
                    Image(systemName: VoiceRecorder.hasRecording ? "checkmark.circle.fill" : "exclamationmark.circle")
                        .foregroundStyle(VoiceRecorder.hasRecording ? .green : .orange)
                    Text(VoiceRecorder.hasRecording ? "Recording ready (\(formatTime(VoiceRecorder.recordingDuration)))" : "No recording yet")
                        .font(.subheadline)
                    Spacer()
                    Button(VoiceRecorder.hasRecording ? "Re-record" : "Record") { showRecorder = true }
                        .buttonStyle(SoftButtonStyle())
                }
            } else {
                labeledSlider("Speed", value: bind(\.rate), range: 0.3...0.62, format: { String(format: "%.0f%%", ($0 / 0.5) * 100) })
                labeledSlider("Pitch", value: bind(\.pitch), range: 0.7...1.3, format: { String(format: "%.2fx", $0) })
            }

            Picker("Mode", selection: Binding(get: { settings.voiceMode }, set: { m in
                store.data.studio.voiceMode = m
                store.data.studio.voiceVolume = m.defaultVolume
                player.setVoiceVolume(m.defaultVolume)
            })) {
                ForEach(VoiceMode.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            Text(settings.voiceMode.detail).font(.caption).foregroundStyle(.white.opacity(0.6))

            labeledSlider("Voice level", value: Binding(get: { settings.voiceVolume }, set: {
                store.data.studio.voiceVolume = $0
                player.setVoiceVolume($0)
            }), range: 0.0...1.0, format: { String(format: "%.0f%%", $0 * 100) })

            Stepper(value: bind(\.layers), in: 1...3) {
                VStack(alignment: .leading) {
                    Text("Layers: \(settings.layers)").font(.subheadline.weight(.semibold))
                    Text("Stack offset voice tracks left/right for a denser subliminal.").font(.caption).foregroundStyle(.white.opacity(0.6))
                }
            }
        }
        .foregroundStyle(.white)
        .tint(Theme.pink)
        .glassCard()
    }

    // MARK: Sound

    private var soundSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionTitle(text: "Soundscape", icon: "waveform")
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 10)], spacing: 10) {
                ForEach(Soundscape.allCases) { s in
                    Button {
                        store.data.studio.soundscape = s
                        player.setSoundscape(s)
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: s.icon).font(.title3)
                            Text(s.title).font(.caption.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity, minHeight: 62)
                        .background {
                            RoundedRectangle(cornerRadius: 14)
                                .fill(settings.soundscape == s ? AnyShapeStyle(Theme.glow) : AnyShapeStyle(Color.white.opacity(0.07)))
                        }
                    }
                }
            }
            if settings.soundscape == .binaural {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Brainwave target").font(.subheadline.weight(.semibold))
                    ForEach(Brainwave.allCases) { b in
                        Button {
                            store.data.studio.brainwave = b
                            player.setBrainwave(b)
                        } label: {
                            HStack {
                                Image(systemName: settings.brainwave == b ? "largecircle.fill.circle" : "circle")
                                    .foregroundStyle(settings.brainwave == b ? Theme.pink : .white.opacity(0.4))
                                Text(b.title).font(.subheadline.weight(.semibold))
                                Text(b.purpose).font(.caption).foregroundStyle(.white.opacity(0.6))
                                Spacer()
                            }
                        }
                    }
                }
            }
            if settings.soundscape != .silence {
                labeledSlider("Background level", value: Binding(get: { settings.bedVolume }, set: {
                    store.data.studio.bedVolume = $0
                    player.setBedVolume($0)
                }), range: 0.0...1.0, format: { String(format: "%.0f%%", $0 * 100) })
            }
        }
        .foregroundStyle(.white)
        .tint(Theme.pink)
        .glassCard()
    }

    // MARK: Timer

    private var timerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(text: "Sleep timer", icon: "timer")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach([5, 10, 20, 30, 45, 60, 90, 0], id: \.self) { m in
                        Button { store.data.studio.durationMinutes = m } label: {
                            Text(m == 0 ? "∞ Loop" : "\(m) min")
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 14).padding(.vertical, 8)
                                .background(settings.durationMinutes == m ? AnyShapeStyle(Theme.glow) : AnyShapeStyle(Color.white.opacity(0.08)), in: Capsule())
                        }
                    }
                }
            }
            Text("Audio fades out gently at the end. Keeps playing with the screen locked.")
                .font(.caption).foregroundStyle(.white.opacity(0.6))
        }
        .foregroundStyle(.white)
        .glassCard()
    }

    private var visualAndScience: some View {
        VStack(spacing: 12) {
            Button { showVisual = true } label: {
                HStack {
                    Image(systemName: "eye.fill").font(.title2)
                    VStack(alignment: .leading) {
                        Text("Visual subliminal").font(.headline)
                        Text("Flash affirmations on screen. Pair it with the audio.").font(.caption).foregroundStyle(.white.opacity(0.7))
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                }
                .foregroundStyle(.white)
                .glassCard()
            }
            Button { showScience = true } label: {
                HStack {
                    Image(systemName: "graduationcap.fill").font(.title2)
                    VStack(alignment: .leading) {
                        Text("The science, honestly").font(.headline)
                        Text("What research says about affirmations & subliminals").font(.caption).foregroundStyle(.white.opacity(0.7))
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                }
                .foregroundStyle(.white)
                .glassCard()
            }
        }
    }

    private func labeledSlider(_ title: String, value: Binding<Float>, range: ClosedRange<Float>, format: @escaping (Float) -> String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).font(.subheadline.weight(.semibold))
                Spacer()
                Text(format(value.wrappedValue)).font(.caption.monospacedDigit()).foregroundStyle(.white.opacity(0.7))
            }
            Slider(value: value, in: range)
        }
    }
}
