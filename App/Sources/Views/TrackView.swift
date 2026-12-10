import StudyCore
import SwiftUI

/// One track of a language (introduction, cheat sheet, interview guide or deep dive), grouped by part.
struct TrackView: View {
    let track: Track
    @Environment(StudyStore.self) private var store
    @State private var query = ""

    var body: some View {
        let catalog = store.catalog[track]
        let forecast = store.forecasts[track]
        List {
            if query.isEmpty {
                Section {
                    if track.kind.isScheduled, let forecast {
                        summary(forecast)
                    } else {
                        referenceSummary(catalog)
                    }
                }
            }
            ForEach(catalog.groups) { group in
                let units = group.unitIDs.compactMap { store.catalog.unit($0) }.filter(matches)
                if !units.isEmpty {
                    Section {
                        ForEach(units) { unit in row(unit) }
                    } header: {
                        groupHeader(group)
                    }
                }
            }
        }
        .navigationTitle(store.language(of: track).map { "\($0.name) \(track.title)" } ?? track.title)
        .searchable(text: $query, prompt: "Search titles")
    }

    private func matches(_ unit: StudyUnit) -> Bool {
        query.isEmpty || unit.title.localizedCaseInsensitiveContains(query) || unit.label.localizedCaseInsensitiveContains(query)
    }

    private func referenceSummary(_ catalog: TrackCatalog) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(store.title(of: track)).font(.headline)
            Text("\(catalog.units.count) sections for quick lookup. Nothing here is scheduled; open it whenever you need it.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }

    private func summary(_ forecast: TrackForecast) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(store.title(of: track)).font(.headline)
            ProgressView(value: forecast.fraction)
                .tint(track.tint)
            HStack {
                Text("\(forecast.doneUnits) of \(forecast.totalUnits) done")
                Spacer()
                if let finish = forecast.finishDay {
                    Text("\(formatMinutes(forecast.remainingMinutes)) left · done by \(finish.formatted(.dateTime.day().month(.abbreviated)))")
                } else if forecast.totalUnits > 0, forecast.doneUnits == forecast.totalUnits {
                    Text("Finished")
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .monospacedDigit()
        }
        .padding(.vertical, 4)
    }

    private func groupHeader(_ group: UnitGroup) -> some View {
        let progress = store.groupProgress(group)
        return HStack(alignment: .firstTextBaseline) {
            Text([group.label, group.title].filter { !$0.isEmpty }.joined(separator: " · "))
            Spacer()
            if progress.total > 0 {
                Text("\(progress.done)/\(progress.total)").monospacedDigit()
            }
        }
    }

    private func row(_ unit: StudyUnit) -> some View {
        UnitLink(route: UnitRoute(unitID: unit.id, review: store.plannedReview(unit.id) != nil)) {
            HStack(spacing: 12) {
                statusIcon(unit)
                    .frame(width: 22)
                UnitTitle(unit: unit)
                Spacer(minLength: 8)
                Text(unit.isReference ? (track.kind == .cheatsheet ? "" : "Reference") : "\(unit.minutes) min")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private func statusIcon(_ unit: StudyUnit) -> some View {
        if unit.isReference {
            Image(systemName: track.kind == .cheatsheet ? "doc.text" : "books.vertical").foregroundStyle(.secondary)
        } else if store.isLearned(unit.id) {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(track.tint)
        } else if store.isPlannedToday(unit.id) {
            Image(systemName: "sun.max.fill").foregroundStyle(.yellow)
                .accessibilityLabel("Planned for today")
        } else {
            Image(systemName: "circle").foregroundStyle(.tertiary)
        }
    }
}
