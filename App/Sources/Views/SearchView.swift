import StudyCore
import SwiftUI

/// Searches sections, Key definitions, interview questions and exercises in every language.
struct SearchView: View {
    @Environment(StudyStore.self) private var store
    @Environment(\.unitNavigator) private var navigator
    @State private var query = ""
    @State private var results: [SearchIndex.Result] = []
    @State private var openCard: Flashcard?

    /// A few Key definitions terms spread across the current language's lectures.
    private var suggestions: [String] {
        guard let id = store.language?.id else { return [] }
        var seen: Set<String> = []
        let firstTerms = store.allFlashcards
            .filter { $0.unitID.hasPrefix(id + "/") && seen.insert($0.unitID).inserted }
            .map(\.termText)
        let step = max(1, firstTerms.count / 6)
        return Array(stride(from: 0, to: firstTerms.count, by: step).map { firstTerms[$0] }.prefix(6))
    }

    var body: some View {
        List {
            if query.trimmingCharacters(in: .whitespaces).isEmpty {
                Section("Try") {
                    ForEach(suggestions, id: \.self) { suggestion in
                        Button {
                            query = suggestion
                        } label: {
                            Label(suggestion, systemImage: "magnifyingglass")
                        }
                    }
                }
                Section {
                    NavigationLink(value: AppRoute.conceptMap) {
                        Label("Concept Map", systemImage: "point.3.connected.trianglepath.dotted")
                    }
                } footer: {
                    Text("How the \(store.language?.name ?? "") lectures build on each other, and which ones need work.")
                }
            } else if results.isEmpty {
                ContentUnavailableView.search(text: query)
            } else {
                // Groups in the order of their best match, so an exact definition comes first.
                let kinds = results.map(\.kind).reduce(into: [SearchIndex.Kind]()) { if !$0.contains($1) { $0.append($1) } }
                ForEach(kinds, id: \.self) { kind in
                    let matches = results.filter { $0.kind == kind }
                    if !matches.isEmpty {
                        Section(kind.title) {
                            ForEach(matches) { result in row(result) }
                        }
                    }
                }
            }
        }
        .navigationTitle("Search")
        #if os(iOS)
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Lectures, terms, questions")
        #else
        .searchable(text: $query, prompt: "Lectures, terms, questions")
        #endif
        .task(id: query) {
            try? await Task.sleep(for: .milliseconds(150))
            guard !Task.isCancelled else { return }
            results = store.aids.search.search(query)
        }
        .sheet(item: $openCard) { card in
            TermSheet(card: card) { unitID in navigator.push(UnitRoute(unitID: unitID)) }
        }
    }

    @ViewBuilder
    private func row(_ result: SearchIndex.Result) -> some View {
        let unit = store.catalog.unit(result.unitID)
        let label = VStack(alignment: .leading, spacing: 3) {
            Text(result.title)
                .font(.headline)
                .lineLimit(2)
            if !result.snippet.isEmpty {
                Text(result.snippet)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }
            if let unit, result.kind != .section || store.languages.count > 1 {
                // With several languages, say which one each match is from.
                let subject = store.languages.count > 1 ? store.language(of: unit.track).map { "\($0.name) · " } ?? "" : ""
                Label(subject + (result.kind == .section ? unit.track.kind.title : unit.displayTitle),
                      systemImage: unit.track.systemImage)
                    .font(.caption)
                    .foregroundStyle(unit.track.tint)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 2)

        if result.kind == .definition, let id = result.itemID, let card = store.card(id) {
            Button { openCard = card } label: { label.contentShape(Rectangle()) }
                .buttonStyle(.plain)
        } else {
            NavigationLink(value: AppRoute.unit(UnitRoute(unitID: result.unitID, blockIndex: result.blockIndex))) {
                label
            }
        }
    }
}

