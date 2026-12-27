import Foundation
import Observation

struct AppData: Codable {
    var userName = ""
    var onboarded = false
    var goals: [Goal] = []
    var affirmations: [Affirmation] = []
    var journal: [JournalEntry] = []
    var practiceDays: [String] = []
    var tone: TonePreference = .mixed
    var reminders = ReminderSettings()
    var voiceIdentifier: String?
    var speechRate: Float = 0.45
    var minutesListened: Double = 0
    var affirmationsRead = 0
    var longestStreak = 0
    var studio = StudioSettings()
}

@Observable
final class AppStore {
    var data: AppData {
        didSet { save() }
    }

    private let fileURL: URL

    init() {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        fileURL = dir.appendingPathComponent("aura-data.json")
        if let raw = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder().decode(AppData.self, from: raw) {
            data = decoded
        } else {
            data = AppData()
        }
    }

    private func save() {
        do {
            let raw = try JSONEncoder().encode(data)
            try raw.write(to: fileURL, options: [.atomic, .completeFileProtection])
        } catch {
            print("Save failed: \(error)")
        }
    }

    // MARK: - Onboarding

    func completeOnboarding(name: String, goals: [Goal], tone: TonePreference, reminders: ReminderSettings) {
        var d = data
        d.userName = name.trimmingCharacters(in: .whitespaces)
        d.goals = goals
        d.tone = tone
        d.reminders = reminders
        d.affirmations = AffirmationEngine.generateAll(goals: goals, name: d.userName)
        d.onboarded = true
        data = d
        refreshReminders()
    }

    // MARK: - Affirmations

    /// Affirmations matching the user's tone preference (custom ones always included).
    var visibleAffirmations: [Affirmation] {
        data.affirmations.filter { a in
            if a.isCustom || a.isFavorite { return true }
            switch data.tone {
            case .gentle: return a.tone == .bridge
            case .bold: return a.tone == .bold
            case .mixed: return true
            }
        }
    }

    var favorites: [Affirmation] { data.affirmations.filter(\.isFavorite) }

    var affirmationOfTheDay: Affirmation? {
        let pool = visibleAffirmations.filter { $0.goalID != nil || $0.isCustom || $0.isFavorite }
        let list = pool.isEmpty ? visibleAffirmations : pool
        guard !list.isEmpty else { return nil }
        let day = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
        return list[day % list.count]
    }

    func dailyDeck(count: Int = 5) -> [Affirmation] {
        let list = visibleAffirmations
        guard !list.isEmpty else { return [] }
        let day = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
        var rng = SeededGenerator(seed: UInt64(day))
        // Mix: favorites first, then goal-specific, then the rest.
        let favs = list.filter(\.isFavorite).shuffled(using: &rng)
        let goalSpecific = list.filter { !$0.isFavorite && $0.goalID != nil }.shuffled(using: &rng)
        let others = list.filter { !$0.isFavorite && $0.goalID == nil }.shuffled(using: &rng)
        var deck: [Affirmation] = []
        deck += favs.prefix(2)
        deck += goalSpecific.prefix(max(0, count - deck.count - 1))
        deck += others.prefix(max(0, count - deck.count))
        if deck.count < count { deck += goalSpecific.dropFirst(count).prefix(count - deck.count) }
        return Array(deck.prefix(count))
    }

    func toggleFavorite(_ id: UUID) {
        guard let i = data.affirmations.firstIndex(where: { $0.id == id }) else { return }
        data.affirmations[i].isFavorite.toggle()
    }

    func isFavorite(_ id: UUID) -> Bool {
        data.affirmations.first(where: { $0.id == id })?.isFavorite ?? false
    }

    func addCustom(text: String, category: GoalCategory) {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        data.affirmations.insert(Affirmation(text: t, category: category, tone: .bold, isFavorite: true, isCustom: true), at: 0)
    }

    func deleteAffirmation(_ id: UUID) {
        data.affirmations.removeAll { $0.id == id }
    }

    func regenerateAll() {
        var d = data
        let keep = d.affirmations.filter { $0.isCustom || $0.isFavorite }
        let keepTexts = Set(keep.map { $0.text.lowercased() })
        let fresh = AffirmationEngine.generateAll(goals: d.goals, name: d.userName)
            .filter { !keepTexts.contains($0.text.lowercased()) }
        d.affirmations = keep + fresh
        data = d
    }

    // MARK: - Goals

    func addGoal(_ goal: Goal) {
        var d = data
        d.goals.append(goal)
        let existing = Set(d.affirmations.map { $0.text.lowercased() })
        var new = AffirmationEngine.generate(for: goal, name: d.userName)
        if !d.goals.dropLast().contains(where: { $0.category == goal.category }) {
            new += AffirmationEngine.bank(for: goal.category)
        }
        d.affirmations += new.filter { !existing.contains($0.text.lowercased()) }
        data = d
    }

    func updateGoal(_ goal: Goal) {
        var d = data
        guard let i = d.goals.firstIndex(where: { $0.id == goal.id }) else { return }
        let wasAchieved = d.goals[i].achieved
        var g = goal
        if g.achieved && !wasAchieved { g.achievedAt = Date() }
        d.goals[i] = g
        d.affirmations.removeAll { $0.goalID == goal.id && !$0.isFavorite && !$0.isCustom }
        let existing = Set(d.affirmations.map { $0.text.lowercased() })
        d.affirmations += AffirmationEngine.generate(for: g, name: d.userName)
            .filter { !existing.contains($0.text.lowercased()) }
        data = d
    }

    func deleteGoal(_ id: UUID) {
        var d = data
        d.goals.removeAll { $0.id == id }
        d.affirmations.removeAll { $0.goalID == id && !$0.isFavorite && !$0.isCustom }
        data = d
    }

    // MARK: - Streaks

    static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func key(_ date: Date) -> String { dayFormatter.string(from: date) }

    var practicedToday: Bool { data.practiceDays.contains(Self.key(Date())) }

    var currentStreak: Int {
        let set = Set(data.practiceDays)
        let cal = Calendar.current
        var day = Date()
        if !set.contains(Self.key(day)) {
            day = cal.date(byAdding: .day, value: -1, to: day) ?? day
        }
        var count = 0
        while set.contains(Self.key(day)) {
            count += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: day) else { break }
            day = prev
        }
        return count
    }

    func markPracticedToday() {
        let k = Self.key(Date())
        guard !data.practiceDays.contains(k) else { return }
        var d = data
        d.practiceDays.append(k)
        data = d
        let streak = currentStreak
        if streak > data.longestStreak { data.longestStreak = streak }
    }

    func last7Days() -> [(label: String, done: Bool, isToday: Bool)] {
        let cal = Calendar.current
        let set = Set(data.practiceDays)
        let f = DateFormatter()
        f.dateFormat = "EEEEE"
        return (0..<7).reversed().compactMap { offset in
            guard let d = cal.date(byAdding: .day, value: -offset, to: Date()) else { return nil }
            return (label: f.string(from: d), done: set.contains(Self.key(d)), isToday: offset == 0)
        }
    }

    // MARK: - Journal

    func todayEntryIndex(create: Bool) -> Int? {
        let cal = Calendar.current
        if let i = data.journal.firstIndex(where: { cal.isDateInToday($0.date) }) { return i }
        guard create else { return nil }
        data.journal.insert(JournalEntry(), at: 0)
        return 0
    }

    var todayMood: Int? {
        todayEntryIndex(create: false).flatMap { data.journal[$0].mood }
    }

    func setMood(_ mood: Int) {
        guard let i = todayEntryIndex(create: true) else { return }
        data.journal[i].mood = mood
    }

    func saveEntry(_ entry: JournalEntry) {
        if let i = data.journal.firstIndex(where: { $0.id == entry.id }) {
            data.journal[i] = entry
        } else {
            data.journal.insert(entry, at: 0)
            data.journal.sort { $0.date > $1.date }
        }
    }

    func deleteEntry(_ id: UUID) {
        data.journal.removeAll { $0.id == id }
    }

    func completeRitual(gratitude: [String], intention: String, affirmationsCount: Int) {
        guard let i = todayEntryIndex(create: true) else { return }
        var d = data
        let g = gratitude.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        if !g.isEmpty { d.journal[i].gratitude = g }
        let intent = intention.trimmingCharacters(in: .whitespaces)
        if !intent.isEmpty { d.journal[i].intention = intent }
        d.affirmationsRead += affirmationsCount
        data = d
        markPracticedToday()
    }

    // MARK: - Listening

    func addListening(seconds: TimeInterval) {
        guard seconds > 5 else { return }
        data.minutesListened += seconds / 60
        if seconds >= 60 { markPracticedToday() }
    }

    func script(for settings: StudioSettings) -> [String] {
        let list: [Affirmation]
        switch settings.source {
        case .everything: list = visibleAffirmations
        case .favorites: list = favorites
        case .mine: list = data.affirmations.filter(\.isCustom)
        case .category: list = visibleAffirmations.filter { $0.category == (settings.category ?? .confidence) }
        }
        return list.map(\.text)
    }

    // MARK: - Reminders

    func refreshReminders() {
        let settings = data.reminders
        let pool = favorites.isEmpty ? visibleAffirmations : favorites + visibleAffirmations.prefix(20)
        let name = data.userName
        Task { await NotificationManager.reschedule(settings: settings, pool: pool.map(\.text), name: name) }
    }

    func resetAll() {
        data = AppData()
        Task { await NotificationManager.clearAll() }
    }
}

/// Deterministic RNG so the "daily deck" stays the same all day.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed &+ 0x9E3779B97F4A7C15 }
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}
