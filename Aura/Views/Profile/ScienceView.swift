import SwiftUI

/// Evidence-based notes. Every feature in Aura maps to one of these.
struct ScienceView: View {
    @Environment(\.dismiss) private var dismiss

    private struct Item: Identifiable {
        let id = UUID()
        let icon: String
        let title: String
        let body: String
        let feature: String
    }

    private let items: [Item] = [
        Item(icon: "brain.head.profile", title: "Self-affirmation activates reward circuits",
             body: "fMRI studies (Cascio et al., 2016) found that self-affirmation activates the brain's self-processing and reward regions (vmPFC, ventral striatum) and predicted later behavior change.",
             feature: "Daily affirmations & ritual"),
        Item(icon: "exclamationmark.triangle", title: "Too-bold statements can backfire",
             body: "Wood, Perunovic & Lee (2009): people with low self-esteem felt worse after repeating \"I am a lovable person\". When a statement feels false, the mind argues back. Bridge statements (\"I am becoming…\") avoid this.",
             feature: "Gentle / Balanced / Bold tone"),
        Item(icon: "person.fill.questionmark", title: "Talk to yourself by name",
             body: "Kross et al. (2014): using your own name or \"you\" in self-talk (distanced self-talk) improved performance and lowered anxiety under stress.",
             feature: "Name-based affirmations"),
        Item(icon: "target", title: "Dreaming alone isn't enough: add a plan",
             body: "Oettingen's research shows positive fantasies alone can reduce effort. Mental contrasting with implementation intentions (WOOP, \"if X, then I will Y\") reliably boosts goal attainment (Gollwitzer & Sheeran, 2006).",
             feature: "Why · Obstacle · Plan on every goal"),
        Item(icon: "heart.text.square", title: "Gratitude & evidence",
             body: "Gratitude journaling is linked to higher well-being (Emmons & McCullough, 2003). Logging small wins gives your brain real evidence for the new identity, so the beliefs stick.",
             feature: "Ritual gratitude & evidence log"),
        Item(icon: "waveform", title: "Subliminals: honest take",
             body: "Lab studies show subliminal cues can nudge behavior only when they match a goal you already have (e.g. Karremans et al., 2006), and the effects are small. Commercial subliminal tapes haven't held up in controlled trials. Use Aura's subliminals as a relaxing repetition ritual, not magic. The audible and whisper modes give you conscious repetition too.",
             feature: "Subliminal / Whisper / Audible modes"),
        Item(icon: "headphones", title: "Binaural beats",
             body: "A 2019 meta-analysis (Garcia-Argibay et al.) found small to moderate effects of binaural beats on anxiety, attention and memory. They need headphones: each ear receives a slightly different tone.",
             feature: "Delta → Gamma presets"),
        Item(icon: "repeat", title: "Repetition builds habits",
             body: "New habits take a median of ~66 days to become automatic (Lally et al., 2010). Streaks and spaced reminders keep you showing up long enough for that to happen.",
             feature: "Streaks & reminders"),
        Item(icon: "person.crop.square", title: "Your own voice",
             body: "We pay special attention to self-relevant stimuli: our own name and voice (the self-reference effect). Recording your affirmations makes them more personal and more memorable.",
             feature: "Record my voice & mirror work"),
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                CosmicBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Aura is built on research, and we're honest about the limits. Affirmations aren't a substitute for professional mental-health care.")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.75))
                        ForEach(items) { item in
                            VStack(alignment: .leading, spacing: 8) {
                                Label(item.title, systemImage: item.icon).font(.headline)
                                Text(item.body).font(.subheadline).foregroundStyle(.white.opacity(0.8))
                                Text("In Aura: \(item.feature)")
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 10).padding(.vertical, 5)
                                    .background(Theme.pink.opacity(0.35), in: Capsule())
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .glassCard()
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("The Science")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}
