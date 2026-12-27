import SwiftUI
import AVFoundation

/// "Mirror work": look yourself in the eyes and say your affirmations (Louise Hay's technique).
/// Front camera preview with affirmations overlaid like a teleprompter.
struct MirrorView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var deck: [Affirmation] = []
    @State private var index = 0
    @State private var cameraAllowed: Bool?

    var body: some View {
        ZStack {
            if cameraAllowed == true {
                CameraPreview().ignoresSafeArea()
            } else {
                CosmicBackground()
            }
            LinearGradient(colors: [.black.opacity(0.55), .clear, .black.opacity(0.7)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack {
                HStack {
                    Text("Mirror work").font(.headline)
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").font(.headline).padding(10).background(.black.opacity(0.3), in: Circle())
                    }
                }
                .padding()
                Text("Look into your own eyes and say it like you mean it.")
                    .font(.subheadline).opacity(0.8)
                Spacer()
                if cameraAllowed == false {
                    Text("Allow camera access in Settings to use the mirror.")
                        .font(.footnote).padding().glassCard()
                }
                if deck.indices.contains(index) {
                    Text(deck[index].text)
                        .font(Theme.serif(30, weight: .semibold))
                        .multilineTextAlignment(.center)
                        .shadow(color: .black, radius: 8)
                        .padding(.horizontal, 24)
                        .id(index)
                        .transition(.opacity.combined(with: .scale(scale: 0.95)))
                }
                HStack(spacing: 16) {
                    Button { index = max(0, index - 1) } label: { Image(systemName: "chevron.left") }
                        .buttonStyle(SoftButtonStyle())
                    Button("Next affirmation") {
                        index = (index + 1) % max(deck.count, 1)
                    }
                    .buttonStyle(GlowButtonStyle())
                }
                .padding(24)
            }
            .foregroundStyle(.white)
        }
        .animation(.easeInOut, value: index)
        .task {
            deck = store.dailyDeck(count: 10)
            switch AVCaptureDevice.authorizationStatus(for: .video) {
            case .authorized: cameraAllowed = true
            case .notDetermined: cameraAllowed = await AVCaptureDevice.requestAccess(for: .video)
            default: cameraAllowed = false
            }
        }
    }
}

struct CameraPreview: UIViewRepresentable {
    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
        let session = AVCaptureSession()

        func start() {
            guard session.inputs.isEmpty,
                  let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
                  let input = try? AVCaptureDeviceInput(device: device),
                  session.canAddInput(input) else { return }
            session.addInput(input)
            previewLayer.session = session
            previewLayer.videoGravity = .resizeAspectFill
            let s = session
            DispatchQueue.global(qos: .userInitiated).async { s.startRunning() }
        }

        func stop() {
            let s = session
            DispatchQueue.global(qos: .userInitiated).async { s.stopRunning() }
        }
    }

    func makeUIView(context: Context) -> PreviewView {
        let v = PreviewView()
        v.start()
        return v
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {}

    static func dismantleUIView(_ uiView: PreviewView, coordinator: ()) {
        uiView.stop()
    }
}
