import SwiftUI
import AVFoundation

struct ProfileView: View {
    @Environment(AppStore.self) private var store
    @Environment(SubliminalPlayer.self) private var player
    @State private var editingGoal: Goal?
    @State private var addingGoal = false
    @State private var confirmReset = false
    @State private var showScience = false
    @State private var celebrateGoal = 0

    var body: some View {
        @Bindable var store = store
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 14) {
                        ZStack {
                            Circle().fill(Theme.glow).frame(width: 58, height: 58)
                            Text(String(store.data.userName.first ?? "✨")).font(.title.bold())
                        }
                        TextField("Your name", text: $store.data.userName)
                            .font(.title3.weight(.semibold))
                    }
                    statsGrid
                }

                Section {
                    ForEach(store.data.goals) { g in
                        Button { editingGoal = g } label: {
                            HStack(spacing: 12) {
                                Image(systemName: g.achieved ? "checkmark.seal.fill" : g.category.icon)
                                    .frame(width: 34, height: 34)
                                    .background(g.category.gradient, in: RoundedRectangle(cornerRadius: 10))
                                    .foregroundStyle(.white)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(g.text).foregroundStyle(.primary).strikethrough(g.achieved)
                                    Text(g.achieved ? "Achieved 🎉" : g.category.title).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .onDelete { idx in idx.map { store.data.goals[$0].id }.forEach(store.deleteGoal) }
                    Button { addingGoal = true } label: { Label("Add a goal", systemImage: "plus.circle.fill") }
                } header: { Text("My goals") } footer: { Text("Editing a goal rewrites its affirmations. Favorites are always kept.") }

                Section("Affirmation style") {
                    Picker("Tone", selection: $store.data.tone) {
                        ForEach(TonePreference.allCases) { Text($0.title).tag($0) }
                    }
                    Text(store.data.tone.subtitle).font(.caption).foregroundStyle(.secondary)
                    Button("Regenerate all affirmations") { store.regenerateAll() }
                }

                Section("Reminders") {
                    Toggle("Affirmation notifications", isOn: $store.data.reminders.enabled)
                    if store.data.reminders.enabled {
                        Stepper("\(store.data.reminders.perDay) per day", value: $store.data.reminders.perDay, in: 1...12)
                        HourPicker(title: "From", hour: $store.data.reminders.startHour)
                        HourPicker(title: "Until", hour: $store.data.reminders.endHour)
                    }
                    Toggle("Bedtime subliminal reminder", isOn: $store.data.reminders.nightReminder)
                    if store.data.reminders.nightReminder {
                        HourPicker(title: "Bedtime", hour: $store.data.reminders.nightHour)
                    }
                }
                .onChange(of: store.data.reminders) { _, r in
                    Task {
                        if r.enabled || r.nightReminder { await NotificationManager.requestAuthorization() }
                        store.refreshReminders()
                    }
                }

                Section("Voice") {
                    Picker("Voice", selection: $store.data.voiceIdentifier) {
                        Text("System default").tag(String?.none)
                        ForEach(SpeechManager.voices, id: \.identifier) { v in
                            Text("\(v.name) (\(v.language))\(v.quality == .enhanced || v.quality == .premium ? " ★" : "")")
                                .tag(Optional(v.identifier))
                        }
                    }
                    VStack(alignment: .leading) {
                        Text("Reading speed")
                        Slider(value: $store.data.speechRate, in: 0.35...0.6)
                    }
                    Button("Test voice") {
                        let name = store.data.userName.isEmpty ? "" : "\(store.data.userName), "
                        SpeechManager.shared.speak("\(name)you are capable of amazing things.", voiceIdentifier: store.data.voiceIdentifier, rate: store.data.speechRate)
                    }
                    Text("Tip: download Enhanced or Premium voices in Settings › Accessibility › Spoken Content › Voices for a much more natural sound.")
                        .font(.caption).foregroundStyle(.secondary)
                }

                Section("Learn") {
                    Button { showScience = true } label: { Label("The science behind affirmations", systemImage: "graduationcap.fill") }
                }

                Section {
                    Button("Reset all data", role: .destructive) { confirmReset = true }
                } footer: {
                    Text("Aura stores everything on your device only.").padding(.bottom, player.isPlaying ? 80 : 0)
                }
            }
            .scrollContentBackground(.hidden)
            .background(CosmicBackground())
            .navigationTitle("Me")
            .sheet(item: $editingGoal) { g in GoalEditor(goal: g, isNew: false) }
            .sheet(isPresented: $addingGoal) { GoalEditor(goal: Goal(category: .confidence, text: ""), isNew: true) }
            .sheet(isPresented: $showScience) { ScienceView() }
            .confirmationDialog("Erase everything?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Erase all data", role: .destructive) {
                    player.stop()
                    store.resetAll()
                }
            } message: { Text("Goals, affirmations, journal and streaks will be deleted.") }
        }
    }

    private var statsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            StatTile(value: "\(store.currentStreak)", label: "Streak", icon: "flame.fill")
            StatTile(value: "\(max(store.data.longestStreak, store.currentStreak))", label: "Best", icon: "trophy.fill")
            StatTile(value: "\(store.data.practiceDays.count)", label: "Days", icon: "calendar")
            StatTile(value: "\(Int(store.data.minutesListened))", label: "Minutes", icon: "headphones")
            StatTile(value: "\(store.data.affirmationsRead)", label: "Affirmed", icon: "sparkles")
            StatTile(value: "\(store.data.goals.filter(\.achieved).count)", label: "Achieved", icon: "checkmark.seal.fill")
        }
        .padding(.vertical, 6)
    }
}

struct StatTile: View {
    let value: String
    let label: String
    let icon: String
    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon).foregroundStyle(Theme.glow)
            Text(value).font(.title3.bold()).monospacedDigit()
            Text(label).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
    }
}

struct GoalEditor: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State var goal: Goal
    let isNew: Bool
    @State private var celebrate = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Area") {
                    Picker("Area", selection: $goal.category) {
                        ForEach(GoalCategory.allCases) { c in
                            Label(c.title, systemImage: c.icon).tag(c)
                        }
                    }
                }
                Section("Goal") {
                    TextField(goal.category.placeholder, text: $goal.text, axis: .vertical)
                        .lineLimit(1...4)
                }
                Section {
                    TextField("Why does this matter to you?", text: $goal.why, axis: .vertical)
                    TextField("What might get in the way?", text: $goal.obstacle, axis: .vertical)
                    TextField("If that happens, I will…", text: $goal.plan, axis: .vertical)
                } header: { Text("Go deeper (WOOP)") } footer: {
                    Text("Wish, Outcome, Obstacle, Plan: a research-backed method that boosts follow-through. Your plan becomes an \"if-then\" affirmation.")
                }
                if !isNew {
                    Section {
                        Toggle("I achieved this! 🎉", isOn: $goal.achieved)
                            .onChange(of: goal.achieved) { _, v in if v { celebrate = true } }
                    }
                    Section("Preview") {
                        ForEach(AffirmationEngine.generate(for: goal, name: store.data.userName).prefix(4)) { a in
                            Text(a.text).font(Theme.serif(16))
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(CosmicBackground(tint: goal.category.colors))
            .navigationTitle(isNew ? "New goal" : "Edit goal")
            .navigationBarTitleDisplayMode(.inline)
            .sensoryFeedback(.success, trigger: celebrate)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isNew ? "Add" : "Save") {
                        goal.text = goal.text.trimmingCharacters(in: .whitespacesAndNewlines)
                        if isNew { store.addGoal(goal) } else { store.updateGoal(goal) }
                        dismiss()
                    }
                    .disabled(goal.text.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
