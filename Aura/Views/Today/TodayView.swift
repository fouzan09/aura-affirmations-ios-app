import SwiftUI

struct TodayView: View {
    @Environment(AppStore.self) private var store
    @Environment(SubliminalPlayer.self) private var player
    @Binding var selectedTab: AppTab

    @State private var showRitual = false
    @State private var showVisual = false
    @State private var showBreath = false
    @State private var showMirror = false

    var body: some View {
        NavigationStack {
            ZStack {
                CosmicBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        header
                        streakRow
                        if let a = store.affirmationOfTheDay {
                            VStack(alignment: .leading, spacing: 10) {
                                SectionTitle(text: "Affirmation of the day", icon: "sun.horizon.fill")
                                AffirmationCard(affirmation: a, minHeight: 260)
                            }
                        }
                        ritualCard
                        moodCard
                        quickActions
                        goalsCard
                    }
                    .padding(.horizontal)
                    .padding(.bottom, player.isPlaying ? 90 : 24)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .fullScreenCover(isPresented: $showRitual) { DailyRitualView() }
        .fullScreenCover(isPresented: $showVisual) { VisualSubliminalView(script: store.script(for: store.data.studio)) }
        .fullScreenCover(isPresented: $showBreath) { BreathingView() }
        .fullScreenCover(isPresented: $showMirror) { MirrorView() }
    }

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        switch h {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        case 17..<22: return "Good evening"
        default: return "Sweet dreams"
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(Date().formatted(.dateTime.weekday(.wide).month().day()).uppercased())
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.6))
                Text(store.data.userName.isEmpty ? greeting : "\(greeting),\n\(store.data.userName)")
                    .font(Theme.serif(34, weight: .semibold))
                    .foregroundStyle(.white)
            }
            Spacer()
        }
        .padding(.top, 12)
    }

    private var streakRow: some View {
        HStack(spacing: 14) {
            VStack(spacing: 2) {
                Image(systemName: "flame.fill")
                    .font(.title)
                    .foregroundStyle(Theme.gold)
                    .symbolEffect(.bounce, value: store.currentStreak)
                Text("\(store.currentStreak)").font(.title2.bold()).monospacedDigit()
                Text("day streak").font(.caption2).foregroundStyle(.secondary)
            }
            .frame(width: 76)
            Divider().frame(height: 60).overlay(.white.opacity(0.2))
            HStack(spacing: 0) {
                ForEach(Array(store.last7Days().enumerated()), id: \.offset) { _, day in
                    VStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .fill(day.done ? AnyShapeStyle(Theme.glow) : AnyShapeStyle(Color.white.opacity(0.08)))
                                .frame(width: 30, height: 30)
                            if day.done { Image(systemName: "checkmark").font(.caption.bold()) }
                        }
                        .overlay(Circle().stroke(day.isToday ? Theme.pink : .clear, lineWidth: 2))
                        Text(day.label).font(.caption2).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .foregroundStyle(.white)
        .glassCard(padding: 14)
    }

    private var ritualCard: some View {
        Button { showRitual = true } label: {
            HStack(spacing: 16) {
                ZStack {
                    Circle().fill(Theme.glow).frame(width: 56, height: 56)
                    Image(systemName: store.practicedToday ? "checkmark" : "play.fill").font(.title2.bold())
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(store.practicedToday ? "Ritual complete ✨" : "Start your 3-minute ritual")
                        .font(.headline)
                    Text("Breathe · Affirm · Gratitude · Intention")
                        .font(.subheadline).foregroundStyle(.white.opacity(0.7))
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.white.opacity(0.5))
            }
            .foregroundStyle(.white)
            .glassCard()
        }
    }

    private var moodCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("How are you feeling?").font(.headline)
            HStack {
                ForEach(1...5, id: \.self) { m in
                    Button {
                        store.setMood(m)
                    } label: {
                        Text(JournalEntry.moodEmoji[m - 1])
                            .font(.system(size: 34))
                            .scaleEffect(store.todayMood == m ? 1.25 : 1)
                            .opacity(store.todayMood == nil || store.todayMood == m ? 1 : 0.4)
                            .frame(maxWidth: .infinity)
                    }
                    .sensoryFeedback(.selection, trigger: store.todayMood)
                }
            }
            .animation(.spring, value: store.todayMood)
        }
        .foregroundStyle(.white)
        .glassCard()
    }

    private var quickActions: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(text: "Tune in", icon: "waveform")
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                QuickTile(title: "Subliminal", subtitle: "Audio session", icon: "headphones", colors: [Theme.violet, .blue]) {
                    selectedTab = .studio
                }
                QuickTile(title: "Visual", subtitle: "Flash subliminal", icon: "eye.fill", colors: [Theme.pink, Theme.violet]) {
                    showVisual = true
                }
                QuickTile(title: "Breathe", subtitle: "Calm your mind", icon: "wind", colors: [.teal, .blue]) {
                    showBreath = true
                }
                QuickTile(title: "Mirror", subtitle: "Say it to yourself", icon: "person.crop.square.fill", colors: [.orange, Theme.pink]) {
                    showMirror = true
                }
            }
        }
    }

    private var goalsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(text: "Your goals", icon: "target")
            ForEach(store.data.goals) { g in
                HStack(spacing: 12) {
                    Image(systemName: g.achieved ? "checkmark.seal.fill" : g.category.icon)
                        .font(.title3)
                        .frame(width: 40, height: 40)
                        .background(g.category.gradient, in: RoundedRectangle(cornerRadius: 12))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(g.text).font(.subheadline.weight(.semibold)).strikethrough(g.achieved)
                        if !g.plan.isEmpty {
                            Text("Plan: \(g.plan)").font(.caption).foregroundStyle(.secondary).lineLimit(1)
                        }
                    }
                    Spacer()
                }
                .foregroundStyle(.white)
            }
            if store.data.goals.isEmpty {
                Text("Add goals in the Me tab to generate affirmations.").font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .glassCard()
    }
}

struct QuickTile: View {
    let title: String
    let subtitle: String
    let icon: String
    let colors: [Color]
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: icon).font(.title2)
                Spacer(minLength: 0)
                Text(title).font(.headline)
                Text(subtitle).font(.caption).foregroundStyle(.white.opacity(0.75))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 110, alignment: .leading)
            .padding(16)
            .background(LinearGradient(colors: colors.map { $0.opacity(0.75) }, startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(.white.opacity(0.15)))
        }
    }
}
