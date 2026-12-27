import SwiftUI

/// Full-screen visual subliminal: a hypnotic animated backdrop with affirmations flashed
/// briefly (subliminal mode) or shown as a calm slideshow.
struct VisualSubliminalView: View {
    @Environment(\.dismiss) private var dismiss
    let script: [String]

    enum Mode: String, CaseIterable { case flash = "Flash", slideshow = "Slideshow" }

    @State private var mode: Mode = .flash
    @State private var flashMs: Double = 80
    @State private var intervalSec: Double = 2
    @State private var textOpacity: Double = 0.85
    @State private var current: String?
    @State private var index = 0
    @State private var showControls = true

    var body: some View {
        ZStack {
            HypnoticBackground()
                .ignoresSafeArea()
                .onTapGesture { withAnimation { showControls.toggle() } }

            if let current {
                Text(current)
                    .font(Theme.serif(mode == .flash ? 34 : 32, weight: .semibold))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white)
                    .opacity(textOpacity)
                    .padding(.horizontal, 30)
                    .shadow(color: .black.opacity(0.4), radius: 10)
                    .allowsHitTesting(false)
                    .transition(.opacity)
            }

            if showControls {
                VStack {
                    HStack {
                        Text(script.isEmpty ? "No affirmations selected" : "\(script.count) affirmations")
                            .font(.caption).opacity(0.7)
                        Spacer()
                        Button { dismiss() } label: {
                            Image(systemName: "xmark").font(.headline).padding(10).background(.black.opacity(0.3), in: Circle())
                        }
                    }
                    Spacer()
                    VStack(spacing: 12) {
                        Picker("Mode", selection: $mode) {
                            ForEach(Mode.allCases, id: \.self) { Text($0.rawValue) }
                        }
                        .pickerStyle(.segmented)
                        if mode == .flash {
                            sliderRow("Flash", value: $flashMs, range: 30...400, label: "\(Int(flashMs)) ms")
                            sliderRow("Every", value: $intervalSec, range: 0.5...6, label: String(format: "%.1f s", intervalSec))
                        } else {
                            sliderRow("Hold", value: $intervalSec, range: 3...12, label: String(format: "%.0f s", intervalSec))
                        }
                        sliderRow("Text", value: $textOpacity, range: 0.1...1, label: "\(Int(textOpacity * 100))%")
                        Text("Tap the background to hide controls. Combine with an audio subliminal for a full session.")
                            .font(.caption2).opacity(0.6).multilineTextAlignment(.center)
                    }
                    .glassCard()
                }
                .padding()
                .foregroundStyle(.white)
                .tint(Theme.pink)
                .transition(.opacity)
            }
        }
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .task(id: mode) { await loop() }
    }

    private func sliderRow(_ title: String, value: Binding<Double>, range: ClosedRange<Double>, label: String) -> some View {
        HStack {
            Text(title).font(.caption.weight(.semibold)).frame(width: 46, alignment: .leading)
            Slider(value: value, in: range)
            Text(label).font(.caption.monospacedDigit()).frame(width: 56, alignment: .trailing)
        }
    }

    private func loop() async {
        guard !script.isEmpty else { return }
        let shuffled = script.shuffled()
        current = nil
        while !Task.isCancelled {
            let text = shuffled[index % shuffled.count]
            index += 1
            switch mode {
            case .flash:
                current = text
                try? await Task.sleep(for: .milliseconds(Int(flashMs)))
                current = nil
                try? await Task.sleep(for: .seconds(intervalSec))
            case .slideshow:
                withAnimation(.easeInOut(duration: 1.2)) { current = text }
                try? await Task.sleep(for: .seconds(intervalSec))
                withAnimation(.easeInOut(duration: 1.0)) { current = nil }
                try? await Task.sleep(for: .seconds(1.1))
            }
        }
    }
}

struct HypnoticBackground: View {
    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let maxR = hypot(size.width, size.height) / 2
                ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(
                    Gradient(colors: [Theme.bgTop, Color(red: 0.25, green: 0.08, blue: 0.35), Theme.bgTop]),
                    startPoint: .zero, endPoint: CGPoint(x: size.width, y: size.height)))
                // Expanding soft rings
                let ringCount = 14
                for i in 0..<ringCount {
                    let phase = (t * 0.12 + Double(i) / Double(ringCount)).truncatingRemainder(dividingBy: 1)
                    let r = phase * maxR
                    let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                    let hue = (0.75 + 0.15 * sin(t * 0.2 + Double(i))).truncatingRemainder(dividingBy: 1)
                    ctx.stroke(Path(ellipseIn: rect),
                               with: .color(Color(hue: hue, saturation: 0.6, brightness: 1).opacity(0.35 * (1 - phase))),
                               lineWidth: 2 + 10 * (1 - phase))
                }
                // Glowing core
                let pulse = 60 + 14 * sin(t * 1.2)
                ctx.fill(Path(ellipseIn: CGRect(x: center.x - pulse, y: center.y - pulse, width: pulse * 2, height: pulse * 2)),
                         with: .radialGradient(Gradient(colors: [Theme.pink.opacity(0.55), .clear]),
                                               center: center, startRadius: 0, endRadius: pulse))
            }
        }
    }
}
