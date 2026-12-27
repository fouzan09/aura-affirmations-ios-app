import SwiftUI

struct BreathPattern: Identifiable, Hashable {
    let id: String
    let name: String
    let detail: String
    let inhale: Double
    let hold1: Double
    let exhale: Double
    let hold2: Double

    static let box = BreathPattern(id: "box", name: "Box", detail: "4-4-4-4 · focus & calm", inhale: 4, hold1: 4, exhale: 4, hold2: 4)
    static let relax = BreathPattern(id: "478", name: "4-7-8", detail: "Deep relaxation & sleep", inhale: 4, hold1: 7, exhale: 8, hold2: 0)
    static let coherent = BreathPattern(id: "coh", name: "Coherent", detail: "5.5 in · 5.5 out · heart coherence", inhale: 5.5, hold1: 0, exhale: 5.5, hold2: 0)
    static let all = [box, relax, coherent]
}

struct BreathingCircle: View {
    let pattern: BreathPattern
    var cycles: Int = 0 // 0 = forever
    var onFinish: (() -> Void)? = nil

    @State private var scale: CGFloat = 0.55
    @State private var label = "Get ready"
    @State private var count = 0

    var body: some View {
        ZStack {
            ForEach(0..<3) { i in
                Circle()
                    .fill(Theme.glow)
                    .opacity(0.18 - Double(i) * 0.05)
                    .frame(width: 260 + CGFloat(i) * 30, height: 260 + CGFloat(i) * 30)
                    .scaleEffect(scale)
            }
            Circle()
                .fill(RadialGradient(colors: [Theme.pink, Theme.violet], center: .center, startRadius: 10, endRadius: 140))
                .frame(width: 240, height: 240)
                .scaleEffect(scale)
                .shadow(color: Theme.pink.opacity(0.5), radius: 30)
            VStack(spacing: 4) {
                Text(label).font(Theme.serif(26, weight: .semibold))
                if cycles > 0 { Text("\(min(count + 1, cycles)) of \(cycles)").font(.caption).opacity(0.7) }
            }
            .foregroundStyle(.white)
            .contentTransition(.opacity)
        }
        .frame(height: 340)
        .task(id: pattern) { await run() }
    }

    private func run() async {
        count = 0
        try? await Task.sleep(for: .seconds(1))
        while !Task.isCancelled {
            for (name, dur, target) in [("Breathe in", pattern.inhale, 1.0), ("Hold", pattern.hold1, 1.0),
                                        ("Breathe out", pattern.exhale, 0.55), ("Hold", pattern.hold2, 0.55)] where dur > 0 {
                guard !Task.isCancelled else { return }
                withAnimation(.easeInOut(duration: 0.3)) { label = name }
                withAnimation(.easeInOut(duration: dur)) { scale = CGFloat(target) }
                try? await Task.sleep(for: .seconds(dur))
            }
            count += 1
            if cycles > 0 && count >= cycles {
                label = "Beautiful"
                try? await Task.sleep(for: .seconds(0.8))
                if !Task.isCancelled { onFinish?() }
                return
            }
        }
    }
}

struct BreathingView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var pattern = BreathPattern.box

    var body: some View {
        ZStack {
            CosmicBackground(tint: [.teal, .blue])
            VStack(spacing: 30) {
                HStack {
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").font(.headline).padding(10).background(.white.opacity(0.1), in: Circle())
                    }
                }
                .padding(.horizontal)
                .foregroundStyle(.white)
                Spacer()
                BreathingCircle(pattern: pattern)
                Spacer()
                Picker("Pattern", selection: $pattern) {
                    ForEach(BreathPattern.all) { p in Text(p.name).tag(p) }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 24)
                Text(pattern.detail).font(.subheadline).foregroundStyle(.white.opacity(0.7))
                    .padding(.bottom, 30)
            }
        }
    }
}
