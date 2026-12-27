import SwiftUI

/// Teleprompter that lets the user record their affirmations in their own voice.
struct RecordVoiceView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppStore.self) private var store
    let script: [String]
    @State private var recorder = VoiceRecorder()
    @State private var hasRecording = VoiceRecorder.hasRecording

    var body: some View {
        NavigationStack {
            ZStack {
                CosmicBackground()
                VStack(spacing: 16) {
                    Text("Read each affirmation slowly, with feeling. Pause between them. 2–5 minutes is perfect — it will loop.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.7))
                        .padding(.horizontal)

                    ScrollView {
                        VStack(alignment: .leading, spacing: 18) {
                            ForEach(Array(script.prefix(30).enumerated()), id: \.offset) { _, line in
                                Text(line)
                                    .font(Theme.serif(22))
                                    .foregroundStyle(.white)
                            }
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .glassCard(padding: 4)
                    .padding(.horizontal)

                    // Level meter
                    HStack(spacing: 3) {
                        ForEach(0..<24) { i in
                            Capsule()
                                .fill(Float(i) / 24 < recorder.level ? AnyShapeStyle(Theme.glow) : AnyShapeStyle(Color.white.opacity(0.1)))
                                .frame(width: 6, height: 8 + CGFloat(i % 6) * 4)
                        }
                    }
                    .frame(height: 34)
                    .animation(.linear(duration: 0.1), value: recorder.level)

                    Text(formatTime(recorder.seconds))
                        .font(.title2.monospacedDigit().bold())
                        .foregroundStyle(.white)

                    HStack(spacing: 30) {
                        Button {
                            recorder.togglePlayback()
                        } label: {
                            Image(systemName: recorder.isPlayingBack ? "stop.fill" : "play.fill")
                                .font(.title2).frame(width: 56, height: 56)
                                .background(.white.opacity(0.1), in: Circle())
                        }
                        .disabled(!hasRecording || recorder.isRecording)
                        .opacity(hasRecording ? 1 : 0.3)

                        Button {
                            if recorder.isRecording {
                                recorder.stopRecording()
                                hasRecording = VoiceRecorder.hasRecording
                                if hasRecording { store.data.studio.useRecording = true }
                            } else {
                                Task { await recorder.start() }
                            }
                        } label: {
                            ZStack {
                                Circle().stroke(.white, lineWidth: 4).frame(width: 82, height: 82)
                                RoundedRectangle(cornerRadius: recorder.isRecording ? 8 : 34)
                                    .fill(.red)
                                    .frame(width: recorder.isRecording ? 34 : 68, height: recorder.isRecording ? 34 : 68)
                            }
                            .animation(.spring(duration: 0.3), value: recorder.isRecording)
                        }

                        Button {
                            recorder.deleteRecording()
                            hasRecording = false
                            store.data.studio.useRecording = false
                        } label: {
                            Image(systemName: "trash")
                                .font(.title2).frame(width: 56, height: 56)
                                .background(.white.opacity(0.1), in: Circle())
                        }
                        .disabled(!hasRecording || recorder.isRecording)
                        .opacity(hasRecording ? 1 : 0.3)
                    }
                    .foregroundStyle(.white)
                    .padding(.bottom, 20)

                    if recorder.permissionDenied {
                        Text("Microphone access is off. Enable it in Settings › Aura.")
                            .font(.footnote).foregroundStyle(.orange)
                    }
                }
            }
            .navigationTitle("Record your voice")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        if recorder.isRecording { recorder.stopRecording() }
                        recorder.stopPlayback()
                        dismiss()
                    }
                }
            }
        }
    }
}
