import StudyCore
import SwiftUI

/// The subject's home (a programming language): its four tracks, with progress, and a
/// switcher (SubjectSwitcher.swift) on its header card and in the toolbar.
struct LearnView: View {
    @Environment(StudyStore.self) private var store
    @Environment(\.unitNavigator) private var navigator

    var body: some View {
        List {
            if let language = store.language {
                Section {
                    SubjectHeaderCard(language: language)
                }

                Section("Tracks") {
                    ForEach(store.currentTracks) { track in
                        trackRow(track)
                    }
                }

                let next = TrackKind.scheduled.compactMap { store.track($0) }.compactMap { store.nextUnit(in: $0) }
                if !next.isEmpty {
                    Section("Continue") {
                        ForEach(next) { unit in
                            UnitLink(route: UnitRoute(unitID: unit.id)) {
                                HStack(spacing: 12) {
                                    Image(systemName: unit.track.systemImage)
                                        .foregroundStyle(unit.track.tint)
                                        .frame(width: 22)
                                    UnitTitle(unit: unit, showGroup: true)
                                    Spacer(minLength: 8)
                                    Text("\(unit.minutes) min")
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            } else {
                ContentUnavailableView("No Subjects", systemImage: "exclamationmark.triangle",
                                       description: Text("Content/languages.json couldn't be read."))
            }
        }
        .navigationTitle(store.language?.name ?? "Learn")
        .toolbar {
            ToolbarItem(placement: .primaryAction) { SubjectToolbarButton() }
        }
    }

    private func trackRow(_ track: Track) -> some View {
        let catalog = store.catalog[track]
        let forecast = store.forecasts[track]
        return Button {
            navigator.push(track)
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    if track.kind.isScheduled {
                        ProgressRing(progress: forecast?.fraction ?? 0, lineWidth: 4, tint: track.tint)
                    } else {
                        Circle().fill(track.tint.opacity(0.15))
                    }
                    Image(systemName: track.systemImage)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(track.tint)
                }
                .frame(width: 40, height: 40)

                VStack(alignment: .leading, spacing: 2) {
                    Text(track.title).font(.headline).foregroundStyle(.primary)
                    Text(store.title(of: track)).font(.subheadline).foregroundStyle(.secondary)
                    Text(detail(track, catalog, forecast))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func detail(_ track: Track, _ catalog: TrackCatalog, _ forecast: TrackForecast?) -> String {
        guard track.kind.isScheduled, let forecast else {
            return "\(catalog.units.count) sections · reference"
        }
        return "\(forecast.doneUnits) of \(forecast.totalUnits) \(track.kind.unitNoun) · \(formatMinutes(catalog.totalMinutes)) in total"
    }
}
