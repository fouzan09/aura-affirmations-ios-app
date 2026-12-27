import SwiftUI

/// Big beautiful affirmation card with actions.
struct AffirmationCard: View {
    @Environment(AppStore.self) private var store
    let affirmation: Affirmation
    var showActions = true
    var minHeight: CGFloat = 240

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                CategoryChip(category: affirmation.category)
                if affirmation.tone == .bridge && !affirmation.isCustom {
                    Text("Gentle")
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(.white.opacity(0.12), in: Capsule())
                }
                Spacer()
            }
            Spacer(minLength: 0)
            Text(affirmation.text)
                .font(Theme.serif(28, weight: .medium))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
                .shadow(color: .black.opacity(0.25), radius: 6, y: 2)
            Spacer(minLength: 0)
            if showActions {
                AffirmationActions(affirmation: affirmation)
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .leading)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 28, style: .continuous).fill(affirmation.category.gradient).opacity(0.85)
                RoundedRectangle(cornerRadius: 28, style: .continuous).fill(
                    RadialGradient(colors: [.white.opacity(0.25), .clear], center: .topTrailing, startRadius: 10, endRadius: 280)
                )
            }
        }
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(.white.opacity(0.18), lineWidth: 1))
        .shadow(color: affirmation.category.colors.last!.opacity(0.4), radius: 20, y: 10)
    }
}

struct AffirmationActions: View {
    @Environment(AppStore.self) private var store
    let affirmation: Affirmation
    @State private var speech = SpeechManager.shared
    @State private var heartBounce = 0

    var body: some View {
        let fav = store.isFavorite(affirmation.id)
        HStack(spacing: 22) {
            Button {
                store.toggleFavorite(affirmation.id)
                heartBounce += 1
            } label: {
                Image(systemName: fav ? "heart.fill" : "heart")
                    .symbolEffect(.bounce, value: heartBounce)
            }
            .sensoryFeedback(.impact(weight: .light), trigger: heartBounce)

            Button {
                if speech.isSpeaking { speech.stop() }
                else { speech.speak(affirmation.text, voiceIdentifier: store.data.voiceIdentifier, rate: store.data.speechRate) }
            } label: {
                Image(systemName: speech.isSpeaking ? "stop.circle.fill" : "speaker.wave.2.fill")
            }

            ShareAffirmationButton(affirmation: affirmation)
            Spacer()
        }
        .font(.title3)
        .foregroundStyle(.white)
    }
}

struct ShareAffirmationButton: View {
    let affirmation: Affirmation
    @State private var image: Image?

    var body: some View {
        Group {
            if let image {
                ShareLink(item: image, message: Text(affirmation.text), preview: SharePreview("My affirmation", image: image)) {
                    Image(systemName: "square.and.arrow.up")
                }
            } else {
                ShareLink(item: affirmation.text) { Image(systemName: "square.and.arrow.up") }
            }
        }
        .task(id: affirmation.id) { image = render() }
    }

    @MainActor private func render() -> Image? {
        let renderer = ImageRenderer(content: ShareCard(affirmation: affirmation))
        renderer.scale = 3
        guard let ui = renderer.uiImage else { return nil }
        return Image(uiImage: ui)
    }
}

/// Story-sized card (9:16) for sharing to Instagram / WhatsApp.
struct ShareCard: View {
    let affirmation: Affirmation
    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.bgTop] + affirmation.category.colors, startPoint: .top, endPoint: .bottom)
            VStack(spacing: 24) {
                Image(systemName: "sparkles").font(.system(size: 34)).foregroundStyle(.white.opacity(0.9))
                Text(affirmation.text)
                    .font(Theme.serif(30, weight: .medium))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 30)
                Text("— made with Aura —")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .frame(width: 360, height: 640)
    }
}
