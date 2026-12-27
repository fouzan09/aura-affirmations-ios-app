import SwiftUI

struct OnboardingView: View {
    @Environment(AppStore.self) private var store

    private enum Step: Int, CaseIterable { case welcome, name, areas, goals, deepen, tone, reminders, building }

    @State private var step: Step = .welcome
    @State private var name = ""
    @State private var selected: [GoalCategory] = []
    @State private var goalTexts: [GoalCategory: String] = [:]
    @State private var whys: [GoalCategory: String] = [:]
    @State private var obstacles: [GoalCategory: String] = [:]
    @State private var plans: [GoalCategory: String] = [:]
    @State private var tone: TonePreference = .mixed
    @State private var reminders = ReminderSettings()
    @State private var buildProgress = 0.0
    @FocusState private var focused: Bool

    var body: some View {
        ZStack {
            CosmicBackground(tint: selected.first?.colors)
            VStack(spacing: 0) {
                if step != .welcome && step != .building {
                    header
                }
                Group {
                    switch step {
                    case .welcome: welcome
                    case .name: nameStep
                    case .areas: areasStep
                    case .goals: goalsStep
                    case .deepen: deepenStep
                    case .tone: toneStep
                    case .reminders: remindersStep
                    case .building: buildingStep
                    }
                }
                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                        removal: .move(edge: .leading).combined(with: .opacity)))
            }
        }
        .animation(.spring(duration: 0.5), value: step)
    }

    // MARK: Header

    private var header: some View {
        HStack {
            Button { go(-1) } label: {
                Image(systemName: "chevron.left").font(.headline).padding(10)
                    .background(.white.opacity(0.1), in: Circle())
            }
            ProgressView(value: Double(step.rawValue), total: Double(Step.allCases.count - 2))
                .tint(Theme.pink)
                .padding(.horizontal, 8)
            Text("\(step.rawValue)/\(Step.allCases.count - 2)")
                .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
        }
        .padding(.horizontal)
        .padding(.top, 8)
        .foregroundStyle(.white)
    }

    private func go(_ delta: Int) {
        focused = false
        guard let next = Step(rawValue: step.rawValue + delta) else { return }
        step = next
    }

    // MARK: Steps

    private var welcome: some View {
        VStack(spacing: 28) {
            Spacer()
            ZStack {
                ForEach(0..<3) { i in
                    Circle()
                        .stroke(Theme.glow, lineWidth: 1.5)
                        .frame(width: CGFloat(120 + i * 50), height: CGFloat(120 + i * 50))
                        .opacity(0.5 - Double(i) * 0.15)
                }
                Image(systemName: "sparkles")
                    .font(.system(size: 64))
                    .foregroundStyle(Theme.glow)
                    .symbolEffect(.pulse)
            }
            VStack(spacing: 12) {
                Text("Aura")
                    .font(Theme.serif(52, weight: .semibold))
                Text("Rewire your mind for the life you want.\nAffirmations & subliminals built from your goals.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white.opacity(0.75))
            }
            .foregroundStyle(.white)
            Spacer()
            Button("Let's begin") { go(1) }
                .buttonStyle(GlowButtonStyle())
                .padding(.horizontal, 24)
                .padding(.bottom, 30)
        }
    }

    private var nameStep: some View {
        StepContainer(title: "What should we call you?",
                      subtitle: "Hearing your own name makes affirmations hit different. Research on self-talk shows using your name builds confidence.",
                      canContinue: true, cta: name.isEmpty ? "Skip" : "Continue", onNext: { go(1) }) {
            TextField("", text: $name, prompt: Text("Your first name").foregroundStyle(.white.opacity(0.4)))
                .font(Theme.serif(28))
                .foregroundStyle(.white)
                .textContentType(.givenName)
                .submitLabel(.next)
                .focused($focused)
                .onSubmit { go(1) }
                .padding()
                .glassCard()
                .onAppear { focused = true }
        }
    }

    private var areasStep: some View {
        StepContainer(title: "What do you want to manifest?",
                      subtitle: "Pick every area you're working on. You can change these anytime.",
                      canContinue: !selected.isEmpty, cta: "Continue (\(selected.count))", onNext: { go(1) }) {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(GoalCategory.allCases) { c in
                    let isOn = selected.contains(c)
                    Button {
                        if isOn { selected.removeAll { $0 == c } } else { selected.append(c) }
                    } label: {
                        VStack(alignment: .leading, spacing: 10) {
                            Image(systemName: c.icon).font(.title2)
                            Text(c.title).font(.subheadline.weight(.semibold)).multilineTextAlignment(.leading)
                        }
                        .frame(maxWidth: .infinity, minHeight: 84, alignment: .leading)
                        .padding(14)
                        .foregroundStyle(.white)
                        .background {
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(isOn ? AnyShapeStyle(c.gradient) : AnyShapeStyle(Color.white.opacity(0.07)))
                        }
                        .overlay(alignment: .topTrailing) {
                            if isOn {
                                Image(systemName: "checkmark.circle.fill").padding(10).foregroundStyle(.white)
                            }
                        }
                        .scaleEffect(isOn ? 1.0 : 0.97)
                    }
                    .sensoryFeedback(.selection, trigger: isOn)
                }
            }
        }
    }

    private var goalsStep: some View {
        StepContainer(title: "Describe each goal in your own words",
                      subtitle: "Be specific. \"Earn $5k a month from design\" beats \"be rich\". We'll turn it into affirmations.",
                      canContinue: selected.contains { !(goalTexts[$0] ?? "").trimmingCharacters(in: .whitespaces).isEmpty },
                      cta: "Continue", onNext: { go(1) }) {
            VStack(spacing: 14) {
                ForEach(selected) { c in
                    VStack(alignment: .leading, spacing: 10) {
                        CategoryChip(category: c)
                        TextField("", text: binding(for: c, in: $goalTexts),
                                  prompt: Text(c.placeholder).foregroundStyle(.white.opacity(0.35)), axis: .vertical)
                            .lineLimit(1...3)
                            .foregroundStyle(.white)
                    }
                    .glassCard(padding: 14)
                }
            }
        }
    }

    private var deepenStep: some View {
        StepContainer(title: "Go deeper (optional)",
                      subtitle: "Science tip: affirmations work best paired with a clear why and an if-then plan for obstacles (WOOP method, Oettingen & Gollwitzer).",
                      canContinue: true, cta: "Continue", onNext: { go(1) }) {
            VStack(spacing: 14) {
                ForEach(selected.filter { !(goalTexts[$0] ?? "").isEmpty }) { c in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Image(systemName: c.icon)
                            Text(goalTexts[c] ?? "").font(.subheadline.weight(.semibold)).lineLimit(2)
                        }
                        field("Why does this matter to you?", binding(for: c, in: $whys))
                        field("What could get in the way?", binding(for: c, in: $obstacles))
                        field("If that happens, I will…", binding(for: c, in: $plans))
                    }
                    .foregroundStyle(.white)
                    .glassCard(padding: 14)
                }
            }
        }
    }

    private func field(_ prompt: String, _ text: Binding<String>) -> some View {
        TextField("", text: text, prompt: Text(prompt).foregroundStyle(.white.opacity(0.35)), axis: .vertical)
            .lineLimit(1...3)
            .padding(10)
            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
    }

    private var toneStep: some View {
        StepContainer(title: "How bold should your affirmations be?",
                      subtitle: "If \"I am a millionaire\" makes your brain say \"no you're not\", gentle bridge statements work better (Wood et al., 2009).",
                      canContinue: true, cta: "Continue", onNext: { go(1) }) {
            VStack(spacing: 12) {
                ForEach(TonePreference.allCases) { t in
                    Button { tone = t } label: {
                        HStack(alignment: .top, spacing: 14) {
                            Image(systemName: tone == t ? "largecircle.fill.circle" : "circle")
                                .font(.title3)
                                .foregroundStyle(tone == t ? Theme.pink : .white.opacity(0.5))
                            VStack(alignment: .leading, spacing: 4) {
                                Text(t.title).font(.headline)
                                Text(t.subtitle).font(.subheadline).foregroundStyle(.white.opacity(0.7))
                                    .multilineTextAlignment(.leading)
                            }
                            Spacer()
                        }
                        .foregroundStyle(.white)
                        .glassCard(padding: 16)
                        .overlay(RoundedRectangle(cornerRadius: 24).stroke(tone == t ? Theme.pink : .clear, lineWidth: 2))
                    }
                }
            }
        }
    }

    private var remindersStep: some View {
        StepContainer(title: "Daily reminders",
                      subtitle: "Repetition is everything. Get your affirmations as gentle notifications through the day.",
                      canContinue: true, cta: "Build my affirmations ✨", onNext: {
                          Task {
                              if reminders.enabled { await NotificationManager.requestAuthorization() }
                              go(1)
                          }
                      }) {
            VStack(spacing: 14) {
                Toggle("Affirmation reminders", isOn: $reminders.enabled)
                    .font(.headline)
                if reminders.enabled {
                    Stepper("\(reminders.perDay) per day", value: $reminders.perDay, in: 1...12)
                    HourPicker(title: "From", hour: $reminders.startHour)
                    HourPicker(title: "Until", hour: $reminders.endHour)
                    Toggle("Bedtime subliminal reminder", isOn: $reminders.nightReminder)
                }
            }
            .foregroundStyle(.white)
            .tint(Theme.pink)
            .glassCard()
        }
    }

    private var buildingStep: some View {
        VStack(spacing: 28) {
            Spacer()
            ZStack {
                Circle().stroke(.white.opacity(0.1), lineWidth: 10).frame(width: 160, height: 160)
                Circle().trim(from: 0, to: buildProgress)
                    .stroke(Theme.glow, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 160, height: 160)
                Image(systemName: "wand.and.stars").font(.system(size: 48)).foregroundStyle(.white)
                    .symbolEffect(.variableColor.iterative)
            }
            Text(buildProgress < 0.4 ? "Reading your goals…" : buildProgress < 0.8 ? "Crafting your affirmations…" : "Tuning your subliminals…")
                .font(Theme.serif(22))
                .foregroundStyle(.white)
                .contentTransition(.opacity)
            Spacer()
        }
        .task {
            for i in 1...20 {
                try? await Task.sleep(for: .milliseconds(110))
                withAnimation { buildProgress = Double(i) / 20 }
            }
            finish()
        }
    }

    private func finish() {
        let goals = selected.compactMap { c -> Goal? in
            let text = (goalTexts[c] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { return nil }
            return Goal(category: c, text: text, why: whys[c] ?? "", obstacle: obstacles[c] ?? "", plan: plans[c] ?? "")
        }
        store.completeOnboarding(name: name, goals: goals, tone: tone, reminders: reminders)
    }

    private func binding(for c: GoalCategory, in dict: Binding<[GoalCategory: String]>) -> Binding<String> {
        Binding(get: { dict.wrappedValue[c] ?? "" }, set: { dict.wrappedValue[c] = $0 })
    }
}

struct StepContainer<Content: View>: View {
    let title: String
    let subtitle: String
    let canContinue: Bool
    let cta: String
    let onNext: () -> Void
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(title).font(Theme.serif(32, weight: .semibold))
                        Text(subtitle).font(.subheadline).foregroundStyle(.white.opacity(0.7))
                    }
                    .foregroundStyle(.white)
                    content()
                }
                .padding(24)
            }
            .scrollDismissesKeyboard(.interactively)
            Button(cta, action: onNext)
                .buttonStyle(GlowButtonStyle())
                .disabled(!canContinue)
                .opacity(canContinue ? 1 : 0.4)
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
        }
    }
}

struct HourPicker: View {
    let title: String
    @Binding var hour: Int
    var body: some View {
        Picker(title, selection: $hour) {
            ForEach(0..<24, id: \.self) { h in
                Text(Self.label(h)).tag(h)
            }
        }
    }
    static func label(_ h: Int) -> String {
        var c = DateComponents(); c.hour = h
        let d = Calendar.current.date(from: c) ?? Date()
        return d.formatted(date: .omitted, time: .shortened)
    }
}
