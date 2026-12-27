import SwiftUI

@main
struct AuraApp: App {
    @State private var store = AppStore()
    @State private var player = SubliminalPlayer()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(player)
                .preferredColorScheme(.dark)
                .tint(Theme.accent)
                .onAppear {
                    let s = store
                    player.onSessionEnded = { [weak s] seconds in
                        DispatchQueue.main.async { s?.addListening(seconds: seconds) }
                    }
                }
        }
    }
}

struct RootView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if store.data.onboarded {
                MainTabView()
                    .transition(.opacity)
            } else {
                OnboardingView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.5), value: store.data.onboarded)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active && store.data.onboarded { store.refreshReminders() }
        }
    }
}

enum AppTab: Hashable {
    case today, library, studio, journal, profile
}

struct MainTabView: View {
    @Environment(SubliminalPlayer.self) private var player
    @State private var tab: AppTab = .today

    var body: some View {
        TabView(selection: $tab) {
            TodayView(selectedTab: $tab)
                .tabItem { Label("Today", systemImage: "sun.max.fill") }
                .tag(AppTab.today)
            LibraryView()
                .tabItem { Label("Affirmations", systemImage: "sparkles") }
                .tag(AppTab.library)
            StudioView()
                .tabItem { Label("Subliminals", systemImage: "waveform.circle.fill") }
                .tag(AppTab.studio)
            JournalView()
                .tabItem { Label("Journal", systemImage: "book.closed.fill") }
                .tag(AppTab.journal)
            ProfileView()
                .tabItem { Label("Me", systemImage: "person.crop.circle.fill") }
                .tag(AppTab.profile)
        }
        .overlay(alignment: .bottom) {
            if player.isPlaying && tab != .studio {
                MiniPlayerBar { tab = .studio }
                    .padding(.horizontal, 12)
                    .padding(.bottom, 58)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring, value: player.isPlaying)
    }
}

struct MiniPlayerBar: View {
    @Environment(SubliminalPlayer.self) private var player
    var onTap: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "waveform")
                .symbolEffect(.variableColor.iterative, isActive: player.isPlaying)
                .foregroundStyle(Theme.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text(player.title).font(.subheadline.weight(.semibold)).lineLimit(1)
                Text(player.duration > 0 ? "\(formatTime(player.remaining)) left" : formatTime(player.elapsed))
                    .font(.caption).foregroundStyle(.secondary).monospacedDigit()
            }
            Spacer()
            Button { player.stop() } label: {
                Image(systemName: "stop.fill").font(.title3)
            }
        }
        .padding(14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(.white.opacity(0.12)))
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
    }
}

func formatTime(_ t: TimeInterval) -> String {
    let s = Int(t.rounded())
    if s >= 3600 { return String(format: "%d:%02d:%02d", s / 3600, (s % 3600) / 60, s % 60) }
    return String(format: "%d:%02d", s / 60, s % 60)
}
