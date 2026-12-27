import SwiftUI
import Charts

struct JournalView: View {
    @Environment(AppStore.self) private var store
    @Environment(SubliminalPlayer.self) private var player
    @State private var editing: JournalEntry?

    struct MoodPoint: Identifiable {
        let id = UUID()
        let date: Date
        let mood: Int
    }

    private var moodPoints: [MoodPoint] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -14, to: Date()) ?? Date()
        return store.data.journal
            .filter { $0.date >= cutoff }
            .compactMap { e in e.mood.map { MoodPoint(date: Calendar.current.startOfDay(for: e.date), mood: $0) } }
            .sorted { $0.date < $1.date }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                CosmicBackground()
                ScrollView {
                    VStack(spacing: 16) {
                        if moodPoints.count >= 2 { moodChart }
                        prompts
                        if store.data.journal.isEmpty {
                            ContentUnavailableView("Your journal is empty",
                                                   systemImage: "book.closed",
                                                   description: Text("Log gratitude, wins and evidence that your affirmations are coming true."))
                                .foregroundStyle(.white)
                        }
                        ForEach(store.data.journal) { entry in
                            Button { editing = entry } label: { JournalCard(entry: entry) }
                                .contextMenu {
                                    Button(role: .destructive) { store.deleteEntry(entry.id) } label: { Label("Delete", systemImage: "trash") }
                                }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, player.isPlaying ? 90 : 24)
                }
            }
            .navigationTitle("Journal")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        if let i = store.todayEntryIndex(create: true) { editing = store.data.journal[i] }
                    } label: { Image(systemName: "square.and.pencil").font(.title3) }
                }
            }
            .sheet(item: $editing) { entry in JournalEditor(entry: entry) }
        }
    }

    private var moodChart: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: "Mood · last 14 days", icon: "chart.xyaxis.line")
            Chart(moodPoints) { p in
                AreaMark(x: .value("Day", p.date, unit: .day), y: .value("Mood", p.mood))
                    .foregroundStyle(LinearGradient(colors: [Theme.pink.opacity(0.4), .clear], startPoint: .top, endPoint: .bottom))
                    .interpolationMethod(.catmullRom)
                LineMark(x: .value("Day", p.date, unit: .day), y: .value("Mood", p.mood))
                    .foregroundStyle(Theme.pink)
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 3))
                PointMark(x: .value("Day", p.date, unit: .day), y: .value("Mood", p.mood))
                    .foregroundStyle(.white)
            }
            .chartYScale(domain: 1...5)
            .chartYAxis {
                AxisMarks(values: [1, 3, 5]) { v in
                    AxisValueLabel {
                        if let m = v.as(Int.self) { Text(JournalEntry.moodEmoji[m - 1]) }
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: 3)) { _ in
                    AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                }
            }
            .frame(height: 150)
        }
        .glassCard()
    }

    private var prompts: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: "Evidence log", icon: "checkmark.seal.fill")
            Text("Your brain believes evidence more than words. Every day, write down one sign that you're becoming the person in your affirmations — no matter how small.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.7))
            Button("Log today's win") {
                if let i = store.todayEntryIndex(create: true) { editing = store.data.journal[i] }
            }
            .buttonStyle(SoftButtonStyle())
        }
        .glassCard()
    }
}

struct JournalCard: View {
    let entry: JournalEntry
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(entry.date.formatted(.dateTime.weekday(.wide).day().month()))
                    .font(.headline)
                Spacer()
                if let e = entry.moodEmoji { Text(e).font(.title2) }
            }
            if !entry.intention.isEmpty {
                Label(entry.intention, systemImage: "target").font(.subheadline)
            }
            if !entry.gratitude.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(entry.gratitude, id: \.self) { g in
                        Label(g, systemImage: "heart.fill").font(.subheadline)
                            .labelStyle(TintedIconLabel(color: Theme.pink))
                    }
                }
            }
            if !entry.wins.isEmpty {
                Label(entry.wins, systemImage: "trophy.fill").font(.subheadline)
                    .labelStyle(TintedIconLabel(color: .yellow))
            }
            if !entry.note.isEmpty {
                Text(entry.note).font(.subheadline).foregroundStyle(.white.opacity(0.7)).lineLimit(3)
            }
        }
        .foregroundStyle(.white)
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }
}

struct TintedIconLabel: LabelStyle {
    let color: Color
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            configuration.icon.foregroundStyle(color).font(.caption)
            configuration.title
        }
    }
}

struct JournalEditor: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State var entry: JournalEntry

    var body: some View {
        NavigationStack {
            Form {
                Section("Mood") {
                    HStack {
                        ForEach(1...5, id: \.self) { m in
                            Button { entry.mood = m } label: {
                                Text(JournalEntry.moodEmoji[m - 1])
                                    .font(.largeTitle)
                                    .opacity(entry.mood == nil || entry.mood == m ? 1 : 0.35)
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                Section("Grateful for") {
                    ForEach(0..<3, id: \.self) { i in
                        TextField("Gratitude \(i + 1)", text: Binding(
                            get: { entry.gratitude.indices.contains(i) ? entry.gratitude[i] : "" },
                            set: { v in
                                while entry.gratitude.count <= i { entry.gratitude.append("") }
                                entry.gratitude[i] = v
                            }))
                    }
                }
                Section("Today's intention") {
                    TextField("Today I will…", text: $entry.intention, axis: .vertical)
                }
                Section {
                    TextField("A sign I'm becoming who I want to be…", text: $entry.wins, axis: .vertical)
                        .lineLimit(2...5)
                } header: { Text("Evidence / win") } footer: { Text("Tiny counts. \"I spoke up in class\" is evidence for \"I am confident\".") }
                Section("Notes") {
                    TextField("Anything on your mind", text: $entry.note, axis: .vertical)
                        .lineLimit(3...10)
                }
            }
            .scrollContentBackground(.hidden)
            .background(CosmicBackground())
            .navigationTitle(entry.date.formatted(date: .abbreviated, time: .omitted))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        entry.gratitude = entry.gratitude.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
                        store.saveEntry(entry)
                        if !entry.wins.isEmpty || !entry.gratitude.isEmpty { store.markPracticedToday() }
                        dismiss()
                    }
                }
            }
        }
    }
}
