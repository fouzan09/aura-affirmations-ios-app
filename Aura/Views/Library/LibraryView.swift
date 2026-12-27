import SwiftUI

struct LibraryView: View {
    @Environment(AppStore.self) private var store
    @Environment(SubliminalPlayer.self) private var player

    enum Filter: String, CaseIterable { case all = "All", favorites = "Favorites", mine = "My Own" }

    @State private var filter: Filter = .all
    @State private var category: GoalCategory?
    @State private var search = ""
    @State private var showAdd = false
    @State private var reader: ReaderStart?
    @State private var confirmRegenerate = false

    struct ReaderStart: Identifiable { let id = UUID(); let list: [Affirmation]; let index: Int }

    private var categories: [GoalCategory] {
        let used = Set(store.data.affirmations.map(\.category))
        return GoalCategory.allCases.filter { used.contains($0) }
    }

    private var filtered: [Affirmation] {
        var list: [Affirmation]
        switch filter {
        case .all: list = store.visibleAffirmations
        case .favorites: list = store.favorites
        case .mine: list = store.data.affirmations.filter(\.isCustom)
        }
        if let category { list = list.filter { $0.category == category } }
        if !search.isEmpty { list = list.filter { $0.text.localizedCaseInsensitiveContains(search) } }
        return list
    }

    var body: some View {
        NavigationStack {
            ZStack {
                CosmicBackground()
                VStack(spacing: 12) {
                    Picker("Filter", selection: $filter) {
                        ForEach(Filter.allCases, id: \.self) { Text($0.rawValue) }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            Button { category = nil } label: {
                                Text("All areas")
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 12).padding(.vertical, 6)
                                    .background(category == nil ? AnyShapeStyle(Theme.glow) : AnyShapeStyle(Color.white.opacity(0.08)), in: Capsule())
                                    .foregroundStyle(.white)
                            }
                            ForEach(categories) { c in
                                Button { category = (category == c ? nil : c) } label: {
                                    CategoryChip(category: c, selected: category == nil || category == c)
                                        .opacity(category == nil || category == c ? 1 : 0.6)
                                }
                            }
                        }
                        .padding(.horizontal)
                    }

                    if filtered.isEmpty {
                        ContentUnavailableView {
                            Label(filter == .favorites ? "No favorites yet" : "Nothing here", systemImage: filter == .favorites ? "heart" : "sparkles")
                        } description: {
                            Text(filter == .favorites ? "Tap the heart on any affirmation to save it here." : "Write your own or add more goals.")
                        }
                        .foregroundStyle(.white)
                        Spacer()
                    } else {
                        List {
                            Section {
                                Button {
                                    reader = ReaderStart(list: filtered.shuffled(), index: 0)
                                } label: {
                                    Label("Play all as slideshow (\(filtered.count))", systemImage: "play.rectangle.fill")
                                        .font(.subheadline.weight(.semibold))
                                }
                                .listRowBackground(Color.white.opacity(0.06))
                            }
                            ForEach(Array(filtered.enumerated()), id: \.element.id) { i, a in
                                AffirmationRow(affirmation: a)
                                    .contentShape(Rectangle())
                                    .onTapGesture { reader = ReaderStart(list: filtered, index: i) }
                                    .listRowBackground(Color.white.opacity(0.06))
                                    .swipeActions(edge: .trailing) {
                                        Button(role: .destructive) { store.deleteAffirmation(a.id) } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                                    .swipeActions(edge: .leading) {
                                        Button { store.toggleFavorite(a.id) } label: {
                                            Label("Favorite", systemImage: a.isFavorite ? "heart.slash" : "heart")
                                        }
                                        .tint(Theme.pink)
                                    }
                            }
                        }
                        .scrollContentBackground(.hidden)
                        .contentMargins(.bottom, player.isPlaying ? 80 : 0, for: .scrollContent)
                    }
                }
            }
            .navigationTitle("Affirmations")
            .searchable(text: $search, prompt: "Search affirmations")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Button { confirmRegenerate = true } label: { Label("Regenerate from goals", systemImage: "wand.and.stars") }
                        Picker("Tone", selection: Binding(get: { store.data.tone }, set: { store.data.tone = $0 })) {
                            ForEach(TonePreference.allCases) { Text($0.title).tag($0) }
                        }
                    } label: { Image(systemName: "slider.horizontal.3") }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showAdd = true } label: { Image(systemName: "plus.circle.fill").font(.title3) }
                }
            }
            .confirmationDialog("Regenerate affirmations?", isPresented: $confirmRegenerate, titleVisibility: .visible) {
                Button("Regenerate") { store.regenerateAll() }
            } message: {
                Text("Favorites and your own affirmations are kept.")
            }
            .sheet(isPresented: $showAdd) { AddAffirmationView() }
            .fullScreenCover(item: $reader) { r in AffirmationReader(list: r.list, startIndex: r.index) }
        }
    }
}

struct AffirmationRow: View {
    let affirmation: Affirmation
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            RoundedRectangle(cornerRadius: 3)
                .fill(affirmation.category.gradient)
                .frame(width: 5)
            VStack(alignment: .leading, spacing: 6) {
                Text(affirmation.text)
                    .font(Theme.serif(18))
                    .foregroundStyle(.white)
                HStack(spacing: 6) {
                    Image(systemName: affirmation.category.icon)
                    Text(affirmation.category.shortTitle)
                    if affirmation.isCustom { Text("· Mine") }
                    if affirmation.tone == .bridge && !affirmation.isCustom { Text("· Gentle") }
                }
                .font(.caption)
                .foregroundStyle(.white.opacity(0.55))
            }
            Spacer()
            if affirmation.isFavorite {
                Image(systemName: "heart.fill").foregroundStyle(Theme.pink).font(.caption)
            }
        }
        .padding(.vertical, 4)
    }
}

/// Full-screen swipeable reader with optional auto-play (speaks each and advances).
struct AffirmationReader: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let list: [Affirmation]
    let startIndex: Int

    @State private var index = 0
    @State private var autoPlay = false
    @State private var speech = SpeechManager.shared

    var body: some View {
        ZStack {
            CosmicBackground(tint: list.indices.contains(index) ? list[index].category.colors : nil)
                .animation(.easeInOut(duration: 0.8), value: index)
            TabView(selection: $index) {
                ForEach(Array(list.enumerated()), id: \.element.id) { i, a in
                    VStack(spacing: 30) {
                        Spacer()
                        CategoryChip(category: a.category)
                        Text(a.text)
                            .font(Theme.serif(34, weight: .medium))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 30)
                        Spacer()
                        AffirmationActions(affirmation: a)
                            .frame(maxWidth: 160)
                            .padding(.bottom, 90)
                    }
                    .tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            VStack {
                HStack {
                    Text("\(index + 1) / \(list.count)").font(.caption.monospacedDigit()).foregroundStyle(.white.opacity(0.6))
                    Spacer()
                    Button { speech.stop(); dismiss() } label: {
                        Image(systemName: "xmark").font(.headline).padding(10).background(.white.opacity(0.1), in: Circle())
                    }
                }
                .padding()
                Spacer()
                Button {
                    autoPlay.toggle()
                    if autoPlay { playCurrent() } else { speech.stop() }
                } label: {
                    Label(autoPlay ? "Stop auto-play" : "Auto-play with voice", systemImage: autoPlay ? "pause.fill" : "play.fill")
                }
                .buttonStyle(SoftButtonStyle())
                .padding(.bottom, 24)
            }
            .foregroundStyle(.white)
        }
        .onAppear { index = startIndex }
        .onDisappear { speech.stop() }
        .onChange(of: index) { _, _ in
            store.data.affirmationsRead += 1
            if autoPlay { playCurrent() }
        }
    }

    private func playCurrent() {
        guard list.indices.contains(index) else { return }
        speech.speak(list[index].text, voiceIdentifier: store.data.voiceIdentifier, rate: store.data.speechRate) {
            guard autoPlay else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                guard autoPlay else { return }
                withAnimation { index = (index + 1) % max(list.count, 1) }
            }
        }
    }
}

struct AddAffirmationView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var category: GoalCategory = .confidence

    var body: some View {
        NavigationStack {
            ZStack {
                CosmicBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        TextField("", text: $text, prompt: Text("I am…").foregroundStyle(.white.opacity(0.35)), axis: .vertical)
                            .font(Theme.serif(24))
                            .lineLimit(3...8)
                            .foregroundStyle(.white)
                            .glassCard()

                        if AffirmationEngine.containsNegative(text) {
                            Label("Tip: your brain focuses on what you mention. Try framing it positively — \"I am calm\" instead of \"I'm not anxious\".", systemImage: "lightbulb.fill")
                                .font(.footnote)
                                .foregroundStyle(.yellow)
                        }

                        HStack {
                            Button {
                                text = AffirmationEngine.polish(text)
                            } label: { Label("Polish to present tense", systemImage: "wand.and.stars") }
                                .buttonStyle(SoftButtonStyle())
                                .disabled(text.isEmpty)
                        }

                        Text("Area").font(.headline).foregroundStyle(.white)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 110))], alignment: .leading, spacing: 8) {
                            ForEach(GoalCategory.allCases) { c in
                                Button { category = c } label: { CategoryChip(category: c, selected: category == c) }
                            }
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Writing powerful affirmations").font(.headline)
                            Text("• Start with \"I am\", \"I have\" or \"I choose\"\n• Present tense, as if it's already true\n• Positive — say what you want, not what you don't\n• Short and emotional beats long and logical\n• If it feels like a lie, add \"I am becoming…\"")
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.7))
                        }
                        .foregroundStyle(.white)
                        .glassCard()
                    }
                    .padding()
                }
            }
            .navigationTitle("New affirmation")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.addCustom(text: AffirmationEngine.polish(text), category: category)
                        dismiss()
                    }
                    .disabled(text.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
