import SwiftUI

enum Theme {
    static let bgTop = Color(red: 0.06, green: 0.04, blue: 0.14)
    static let bgBottom = Color(red: 0.14, green: 0.05, blue: 0.22)
    static let accent = Color(red: 0.80, green: 0.60, blue: 1.00)
    static let pink = Color(red: 0.98, green: 0.55, blue: 0.75)
    static let violet = Color(red: 0.58, green: 0.45, blue: 1.00)
    static let glow = LinearGradient(colors: [pink, violet], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let gold = LinearGradient(colors: [Color(red: 1, green: 0.85, blue: 0.4), Color(red: 1, green: 0.55, blue: 0.25)], startPoint: .top, endPoint: .bottom)

    static func serif(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
}

/// Slowly drifting nebula background used across the app.
struct CosmicBackground: View {
    var tint: [Color]? = nil
    @State private var drift = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.bgTop, Theme.bgBottom], startPoint: .top, endPoint: .bottom)
            Circle()
                .fill((tint?.first ?? Theme.violet).opacity(0.38))
                .frame(width: 420, height: 420)
                .blur(radius: 100)
                .offset(x: drift ? -130 : 110, y: drift ? -280 : -170)
            Circle()
                .fill((tint?.last ?? Theme.pink).opacity(0.26))
                .frame(width: 360, height: 360)
                .blur(radius: 100)
                .offset(x: drift ? 150 : -90, y: drift ? 320 : 190)
            Circle()
                .fill(Color.blue.opacity(0.18))
                .frame(width: 300, height: 300)
                .blur(radius: 90)
                .offset(x: drift ? 120 : -140, y: drift ? -40 : 80)
            StarField()
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.easeInOut(duration: 14).repeatForever(autoreverses: true)) { drift = true }
        }
    }
}

struct StarField: View {
    private let stars: [(CGPoint, CGFloat, Double)] = (0..<70).map { _ in
        (CGPoint(x: .random(in: 0...1), y: .random(in: 0...1)), .random(in: 0.6...2.0), .random(in: 0.15...0.7))
    }
    var body: some View {
        Canvas { ctx, size in
            for (p, r, o) in stars {
                let rect = CGRect(x: p.x * size.width, y: p.y * size.height, width: r, height: r)
                ctx.fill(Path(ellipseIn: rect), with: .color(.white.opacity(o)))
            }
        }
        .allowsHitTesting(false)
    }
}

struct GlassCard: ViewModifier {
    var padding: CGFloat = 18
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(.white.opacity(0.12), lineWidth: 1))
    }
}

extension View {
    func glassCard(padding: CGFloat = 18) -> some View { modifier(GlassCard(padding: padding)) }
}

struct GlowButtonStyle: ButtonStyle {
    var gradient: LinearGradient = Theme.glow
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(gradient, in: Capsule())
            .shadow(color: Theme.pink.opacity(0.35), radius: 16, y: 6)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
    }
}

struct SoftButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(.white.opacity(configuration.isPressed ? 0.2 : 0.1), in: Capsule())
    }
}

struct CategoryChip: View {
    let category: GoalCategory
    var selected = true
    var body: some View {
        Label(category.shortTitle, systemImage: category.icon)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .foregroundStyle(.white)
            .background {
                if selected {
                    Capsule().fill(category.gradient)
                } else {
                    Capsule().fill(.white.opacity(0.08))
                }
            }
    }
}

struct SectionTitle: View {
    let text: String
    var icon: String? = nil
    var body: some View {
        HStack(spacing: 6) {
            if let icon { Image(systemName: icon).foregroundStyle(Theme.accent) }
            Text(text).font(.headline)
            Spacer()
        }
        .foregroundStyle(.white)
    }
}
