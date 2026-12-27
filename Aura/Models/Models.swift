import SwiftUI

// MARK: - Goals

enum GoalCategory: String, Codable, CaseIterable, Identifiable {
    case wealth, career, health, fitness, love, selfLove, confidence, peace, focus, spirituality, creativity, relationships, learning, sleep

    var id: String { rawValue }

    var title: String {
        switch self {
        case .wealth: "Wealth & Money"
        case .career: "Career & Success"
        case .health: "Health & Healing"
        case .fitness: "Fitness & Body"
        case .love: "Love & Romance"
        case .selfLove: "Self-Love"
        case .confidence: "Confidence"
        case .peace: "Calm & Anxiety Relief"
        case .focus: "Focus & Discipline"
        case .spirituality: "Spirituality"
        case .creativity: "Creativity"
        case .relationships: "Friends & Family"
        case .learning: "Studies & Learning"
        case .sleep: "Deep Sleep"
        }
    }

    var shortTitle: String {
        switch self {
        case .wealth: "Wealth"
        case .career: "Career"
        case .health: "Health"
        case .fitness: "Fitness"
        case .love: "Love"
        case .selfLove: "Self-Love"
        case .confidence: "Confidence"
        case .peace: "Calm"
        case .focus: "Focus"
        case .spirituality: "Spirit"
        case .creativity: "Creativity"
        case .relationships: "Relationships"
        case .learning: "Learning"
        case .sleep: "Sleep"
        }
    }

    var icon: String {
        switch self {
        case .wealth: "dollarsign.circle.fill"
        case .career: "briefcase.fill"
        case .health: "cross.case.fill"
        case .fitness: "figure.run"
        case .love: "heart.fill"
        case .selfLove: "sparkles"
        case .confidence: "bolt.fill"
        case .peace: "leaf.fill"
        case .focus: "scope"
        case .spirituality: "moon.stars.fill"
        case .creativity: "paintpalette.fill"
        case .relationships: "person.2.fill"
        case .learning: "book.fill"
        case .sleep: "bed.double.fill"
        }
    }

    var placeholder: String {
        switch self {
        case .wealth: "e.g. Earn $10k a month from my business"
        case .career: "e.g. Land a senior role at a top company"
        case .health: "e.g. Heal my gut and feel energetic"
        case .fitness: "e.g. Lose 8 kg and build visible abs"
        case .love: "e.g. Attract a loving, loyal partner"
        case .selfLove: "e.g. Fully accept and love myself"
        case .confidence: "e.g. Speak up confidently in meetings"
        case .peace: "e.g. Let go of anxiety and overthinking"
        case .focus: "e.g. Study 4 hours a day without my phone"
        case .spirituality: "e.g. Meditate daily and feel connected"
        case .creativity: "e.g. Finish and publish my first album"
        case .relationships: "e.g. Build deeper bonds with my family"
        case .learning: "e.g. Ace my final exams"
        case .sleep: "e.g. Fall asleep easily and wake refreshed"
        }
    }

    var colors: [Color] {
        switch self {
        case .wealth: [Color(red: 0.98, green: 0.80, blue: 0.30), Color(red: 0.90, green: 0.50, blue: 0.10)]
        case .career: [Color(red: 0.35, green: 0.60, blue: 1.00), Color(red: 0.20, green: 0.30, blue: 0.80)]
        case .health: [Color(red: 0.30, green: 0.90, blue: 0.70), Color(red: 0.10, green: 0.60, blue: 0.50)]
        case .fitness: [Color(red: 1.00, green: 0.45, blue: 0.35), Color(red: 0.85, green: 0.20, blue: 0.30)]
        case .love: [Color(red: 1.00, green: 0.45, blue: 0.65), Color(red: 0.85, green: 0.20, blue: 0.45)]
        case .selfLove: [Color(red: 0.98, green: 0.60, blue: 0.85), Color(red: 0.70, green: 0.40, blue: 0.95)]
        case .confidence: [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 0.95, green: 0.35, blue: 0.20)]
        case .peace: [Color(red: 0.50, green: 0.85, blue: 0.95), Color(red: 0.30, green: 0.55, blue: 0.85)]
        case .focus: [Color(red: 0.55, green: 0.75, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.95)]
        case .spirituality: [Color(red: 0.70, green: 0.55, blue: 1.00), Color(red: 0.35, green: 0.25, blue: 0.75)]
        case .creativity: [Color(red: 1.00, green: 0.55, blue: 0.45), Color(red: 0.75, green: 0.35, blue: 0.95)]
        case .relationships: [Color(red: 0.95, green: 0.70, blue: 0.45), Color(red: 0.90, green: 0.45, blue: 0.50)]
        case .learning: [Color(red: 0.45, green: 0.90, blue: 0.55), Color(red: 0.20, green: 0.65, blue: 0.60)]
        case .sleep: [Color(red: 0.40, green: 0.45, blue: 0.95), Color(red: 0.15, green: 0.15, blue: 0.45)]
        }
    }

    var gradient: LinearGradient {
        LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

struct Goal: Codable, Identifiable, Hashable {
    var id = UUID()
    var category: GoalCategory
    var text: String
    /// Why this matters (fuels motivation).
    var why: String = ""
    /// WOOP / implementation intention: the main obstacle…
    var obstacle: String = ""
    /// …and the "if-then" plan to beat it.
    var plan: String = ""
    var createdAt = Date()
    var achieved = false
    var achievedAt: Date?
}

// MARK: - Affirmations

/// Bold = "I am rich." Bridge = "I am learning to welcome wealth."
/// Research (Wood et al., 2009) shows bold statements can backfire when they feel untrue,
/// so we generate gentler "bridge" statements too.
enum AffirmationTone: String, Codable, CaseIterable {
    case bold, bridge
}

enum TonePreference: String, Codable, CaseIterable, Identifiable {
    case gentle, mixed, bold
    var id: String { rawValue }
    var title: String {
        switch self {
        case .gentle: "Gentle"
        case .mixed: "Balanced"
        case .bold: "Bold"
        }
    }
    var subtitle: String {
        switch self {
        case .gentle: "\"I am becoming more confident every day.\" Best if bold statements feel fake right now."
        case .mixed: "A blend of gentle bridge statements and powerful declarations."
        case .bold: "\"I am confident. I am magnetic.\" Pure, present-tense power statements."
        }
    }
}

struct Affirmation: Codable, Identifiable, Hashable {
    var id = UUID()
    var text: String
    var category: GoalCategory
    var tone: AffirmationTone = .bold
    var goalID: UUID?
    var isFavorite = false
    var isCustom = false
    var createdAt = Date()
}

// MARK: - Journal

struct JournalEntry: Codable, Identifiable, Hashable {
    var id = UUID()
    var date = Date()
    var mood: Int? // 1...5
    var gratitude: [String] = []
    var wins: String = ""
    var intention: String = ""
    var note: String = ""

    static let moodEmoji = ["😞", "😕", "😐", "🙂", "🤩"]
    var moodEmoji: String? { mood.map { Self.moodEmoji[max(0, min(4, $0 - 1))] } }
}

// MARK: - Subliminal studio

enum Soundscape: String, Codable, CaseIterable, Identifiable {
    case binaural, pinkNoise, brownNoise, ocean, rain, silence
    var id: String { rawValue }
    var title: String {
        switch self {
        case .binaural: "Binaural"
        case .pinkNoise: "Pink Noise"
        case .brownNoise: "Brown Noise"
        case .ocean: "Ocean"
        case .rain: "Rain"
        case .silence: "Voice Only"
        }
    }
    var icon: String {
        switch self {
        case .binaural: "headphones"
        case .pinkNoise: "waveform"
        case .brownNoise: "waveform.path"
        case .ocean: "water.waves"
        case .rain: "cloud.rain.fill"
        case .silence: "person.wave.2.fill"
        }
    }
}

enum Brainwave: String, Codable, CaseIterable, Identifiable {
    case delta, theta, alpha, beta, gamma
    var id: String { rawValue }
    var beat: Double {
        switch self {
        case .delta: 2
        case .theta: 6
        case .alpha: 10
        case .beta: 18
        case .gamma: 40
        }
    }
    var title: String {
        switch self {
        case .delta: "Delta"
        case .theta: "Theta"
        case .alpha: "Alpha"
        case .beta: "Beta"
        case .gamma: "Gamma"
        }
    }
    var purpose: String {
        switch self {
        case .delta: "Deep sleep · 2 Hz"
        case .theta: "Meditation & visualization · 6 Hz"
        case .alpha: "Relaxed reprogramming · 10 Hz"
        case .beta: "Alert focus · 18 Hz"
        case .gamma: "Peak concentration · 40 Hz"
        }
    }
}

enum VoiceMode: String, Codable, CaseIterable, Identifiable {
    case subliminal, whisper, audible
    var id: String { rawValue }
    var title: String {
        switch self {
        case .subliminal: "Subliminal"
        case .whisper: "Whisper"
        case .audible: "Audible"
        }
    }
    var defaultVolume: Float {
        switch self {
        case .subliminal: 0.05
        case .whisper: 0.2
        case .audible: 0.8
        }
    }
    var detail: String {
        switch self {
        case .subliminal: "Voice sits just under the soundscape, barely perceptible."
        case .whisper: "Softly audible beneath the music."
        case .audible: "Clear affirmation loop you can repeat along with."
        }
    }
}

enum ScriptSource: String, Codable, CaseIterable, Identifiable {
    case everything, favorites, mine, category
    var id: String { rawValue }
    var title: String {
        switch self {
        case .everything: "All my goals"
        case .favorites: "Favorites"
        case .mine: "Written by me"
        case .category: "One area"
        }
    }
}

struct StudioSettings: Codable, Hashable {
    var soundscape: Soundscape = .binaural
    var brainwave: Brainwave = .alpha
    var voiceMode: VoiceMode = .subliminal
    var voiceVolume: Float = 0.05
    var bedVolume: Float = 0.5
    var layers: Int = 1
    var rate: Float = 0.5
    var pitch: Float = 1.0
    var durationMinutes: Int = 20 // 0 = loop forever
    var useRecording = false
    var source: ScriptSource = .everything
    var category: GoalCategory? = nil
}

struct ReminderSettings: Codable, Hashable {
    var enabled = true
    var perDay = 3
    var startHour = 9
    var endHour = 21
    var nightReminder = true
    var nightHour = 22
}
