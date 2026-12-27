import SwiftUI

/// Guided 3-minute routine: breathe → affirm (say each out loud) → gratitude → intention.
struct DailyRitualView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    private enum Phase: Int { case breathe, affirm, gratitude, intention, done }

    @State private var phase: Phase = .breathe
    @State private var deck: [Affirmation] = []
    @State private var index = 0
    @State private var repeats = 0
    @State private var autoSpeak = true
    @State private var gratitude = ["", "", ""]
    @State private var intention = ""
    @State private var speech = SpeechManager.shared
    @State private var celebrate = false

    var body: some View {
        ZStack {
            CosmicBackground(tint: deck.indices.contains(index) ? deck[index].category.colors : nil)
            VStack {
                HStack {
                    Button { speech.stop(); dismiss() } label: {
                        Image(systemName: "xmark").font(.headline).padding(10).background(.white.opacity(0.1), in: Circle())
                    }
                    Spacer()
                    Text(phaseTitle).font(.subheadline.weight(.semibold)).foregroundStyle(.white.opacity(0.7))
                    Spacer()
                    Color.clear.frame(width: 40, height: 40)
                }
                .padding(.horizontal)
                .foregroundStyle(.white)

                Spacer()
                content
                Spacer()
            }
        }
        .onAppear { if deck.isEmpty { deck = store.dailyDeck(count: 5) } }
        .onDisappear { speech.stop() }
        .animation(.spring(duration: 0.5), value: phase)
        .animation(.spring(duration: 0.4), value: index)
    }

    private var phaseTitle: String {
        switch phase {
        case .breathe: "1 · Breathe"
        case .affirm: "2 · Affirm (\(min(index + 1, max(deck.count, 1)))/\(deck.count))"
        case .gratitude: "3 · Gratitude"
        case .intention: "4 · Intention"
        case .done: "Complete"
        }
    }

    @ViewBuilder private var content: some View {
        switch phase {
        case .breathe:
            VStack(spacing: 30) {
                BreathingCircle(pattern: .box, cycles: 2) { phase = .affirm; speakCurrent() }
                Button("Skip") { phase = .affirm; speakCurrent() }.buttonStyle(SoftButtonStyle())
            }
        case .affirm:
            affirmStep
        case .gratitude:
            gratitudeStep
        case .intention:
            intentionStep
        case .done:
            doneStep
        }
    }

    private var affirmStep: some View {
        VStack(spacing: 28) {
            if deck.indices.contains(index) {
                Text(deck[index].text)
                    .font(Theme.serif(32, weight: .medium))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 28)
                    .id(deck[index].id)
                    .transition(.asymmetric(insertion: .scale(scale: 0.9).combined(with: .opacity), removal: .opacity))
                Text("Say it out loud, slowly. Feel it as already true.")
                    .font(.subheadline).foregroundStyle(.white.opacity(0.6))
                HStack(spacing: 8) {
                    ForEach(0..<3) { i in
                        Circle().fill(i < repeats ? Theme.pink : .white.opacity(0.2)).frame(width: 10, height: 10)
                    }
                }
            } else {
                Text("Add a goal to get personal affirmations.").foregroundStyle(.white)
            }
            VStack(spacing: 12) {
                Button(repeats < 2 ? "I said it (\(repeats + 1)/3)" : "I believe it ✨") {
                    nextRepeat()
                }
                .buttonStyle(GlowButtonStyle())
                .sensoryFeedback(.impact(weight: .medium), trigger: repeats)
                HStack {
                    Toggle(isOn: $autoSpeak) { Label("Read aloud", systemImage: "speaker.wave.2") }
                        .toggleStyle(.button)
                        .tint(Theme.pink)
                    Spacer()
                    Button("Next") { advance() }.buttonStyle(SoftButtonStyle())
                }
                .foregroundStyle(.white)
            }
            .padding(.horizontal, 24)
        }
    }

    private func nextRepeat() {
        if repeats < 2 { repeats += 1; return }
        advance()
    }

    private func advance() {
        repeats = 0
        if index + 1 < deck.count {
            index += 1
            speakCurrent()
        } else {
            speech.stop()
            phase = .gratitude
        }
    }

    private func speakCurrent() {
        guard autoSpeak, deck.indices.contains(index) else { return }
        speech.speak(deck[index].text, voiceIdentifier: store.data.voiceIdentifier, rate: store.data.speechRate)
    }

    private var gratitudeStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Three things you're grateful for")
                .font(Theme.serif(28, weight: .semibold))
            Text("Gratitude primes your brain to notice evidence that your goals are coming true.")
                .font(.subheadline).foregroundStyle(.white.opacity(0.65))
            ForEach(0..<3, id: \.self) { i in
                HStack {
                    Text("\(i + 1)").font(.headline).foregroundStyle(Theme.pink).frame(width: 24)
                    TextField("", text: $gratitude[i], prompt: Text(["My health", "Someone who loves me", "A small win today"][i]).foregroundStyle(.white.opacity(0.3)))
                }
                .padding(14)
                .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 14))
            }
            Button("Continue") { phase = .intention }
                .buttonStyle(GlowButtonStyle())
                .padding(.top, 8)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 24)
    }

    private var intentionStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Set today's intention")
                .font(Theme.serif(28, weight: .semibold))
            Text("One concrete action that moves you toward your goals today.")
                .font(.subheadline).foregroundStyle(.white.opacity(0.65))
            TextField("", text: $intention, prompt: Text("Today I will…").foregroundStyle(.white.opacity(0.3)), axis: .vertical)
                .lineLimit(2...4)
                .padding(14)
                .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 14))
            if let plan = store.data.goals.first(where: { !$0.plan.isEmpty && !$0.obstacle.isEmpty && !$0.achieved }) {
                Label("Remember your plan: if \(AffirmationEngine.lowerFirst(plan.obstacle)), \(AffirmationEngine.lowerFirst(plan.plan))", systemImage: "lightbulb.fill")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.75))
            }
            Button("Complete ritual") {
                store.completeRitual(gratitude: gratitude, intention: intention, affirmationsCount: deck.count)
                phase = .done
                celebrate = true
            }
            .buttonStyle(GlowButtonStyle())
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 24)
    }

    private var doneStep: some View {
        VStack(spacing: 22) {
            ZStack {
                ForEach(0..<12) { i in
                    Image(systemName: "sparkle")
                        .font(.title2)
                        .foregroundStyle(Theme.glow)
                        .offset(y: celebrate ? -110 : 0)
                        .rotationEffect(.degrees(Double(i) * 30))
                        .opacity(celebrate ? 0.9 : 0)
                }
                Image(systemName: "flame.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(Theme.gold)
                    .symbolEffect(.bounce, value: celebrate)
            }
            .frame(height: 260)
            .animation(.spring(duration: 1.0), value: celebrate)
            Text("\(store.currentStreak) day streak!")
                .font(Theme.serif(36, weight: .bold))
            Text("You showed up for yourself today. That's how new beliefs are built.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.7))
                .padding(.horizontal, 30)
            Button("Done") { dismiss() }
                .buttonStyle(GlowButtonStyle())
                .padding(.horizontal, 24)
                .padding(.top, 10)
        }
        .foregroundStyle(.white)
        .sensoryFeedback(.success, trigger: celebrate)
    }
}
