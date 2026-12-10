import StudyCore
import SwiftUI

/// The subject's home (a language or a game engine): its four tracks, with progress, and a
/// switcher, grouped into Languages and Game Engines, when there is more than one subject.
struct LearnView: View {
    @Environment(StudyStore.self) private var store
    @Environment(\.unitNavigator) private var navigator

    var body: some View {
        List {
            if let language = store.language {
                Section {
                    header(language)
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
            if store.languages.count > 1 {
                ToolbarItem(placement: .primaryAction) { languageMenu }
            }
        }
    }

    private var languageMenu: some View {
        Menu {
            Picker("Subject", selection: Binding(
                get: { store.language?.id ?? "" },
                set: { store.selectLanguage($0) })) {
                ForEach(store.subjectGroups) { group in
                    Section(group.category.title) {
                        ForEach(group.subjects) { language in
                            Label(language.name, systemImage: language.systemImage).tag(language.id)
                        }
                    }
                }
            }
        } label: {
            Label("Subject", systemImage: "globe")
        }
    }

    private func header(_ language: LanguageInfo) -> some View {
        HStack(spacing: 14) {
            Image(systemName: language.systemImage)
                .font(.title)
                .foregroundStyle(.white)
                .frame(width: 56, height: 56)
                .background(language.tint.gradient, in: RoundedRectangle(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 3) {
                Text(language.name).font(.title2.weight(.semibold))
                if let version = language.version {
                    Text(version).font(.subheadline).foregroundStyle(.secondary)
                }
                Text("Introduction, cheat sheet, interview guide and deep dive")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 4)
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
