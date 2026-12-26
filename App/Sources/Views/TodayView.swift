import StudyCore
import SwiftUI

struct TodayView: View {
    var onSelectTab: (AppTab) -> Void
    @Environment(StudyStore.self) var store
    @Environment(\.unitNavigator) var navigator
    @Environment(Preferences.self) private var preferences
    private let session = StudySession.shared

    var body: some View {
        Group {
            #if os(macOS)
            dashboard
            #else
            list
            #endif
        }
        .navigationTitle(store.languages.count > 1 ? "Today" : store.language.map { "Today · \($0.name)" } ?? "Today")
        .toolbar {
            ToolbarItem(placement: .navigation) { SubjectToolbarButton() }
        }
        #if os(iOS)
        .listStyle(.insetGrouped)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                NavigationLink(value: AppRoute.settings) {
                    Label("Settings", systemImage: "gearshape")
                }
            }
        }
        #endif
    }

    #if os(iOS)
    private var list: some View {
        let plan = store.todayPlan
        return List {
            Section {
                header(plan)
            }
            .listRowSeparator(.hidden)

            if plan.isComplete {
                Section {
                    completeBanner
                }
            }

            if !store.skills.isEmpty {
                Section {
                    NavigationLink(value: AppRoute.skills) { skillsLabel }
                }
            }

            TodayNewsSection()

            TodayCoursesSection()

            if session.isAvailable, !plan.isComplete, !plan.items.isEmpty {
                Section {
                    Button {
                        withAnimation { session.isActive ? session.end() : session.start() }
                    } label: {
                        Label(session.isActive ? "End Study Session" : "Start Study Session",
                              systemImage: session.isActive ? "stop.circle" : "play.circle.fill")
                    }
                } footer: {
                    Text(session.isActive
                         ? "Your session is on the Lock Screen and in the Dynamic Island. It ends by itself when today's plan is done."
                         : "Shows the current lesson and the minutes left on the Lock Screen and in the Dynamic Island.")
                }
            }

            ForEach(TrackKind.scheduled) { kind in
                planSection(kind.title, footer: footer(for: kind), items: plan.items(kind, .learn), tint: kind.tint)
            }
            planSection("Review", footer: reviewFooter,
                        items: plan.items.filter { $0.kind == .review }, tint: .teal)

            PracticeSections(compact: true)

            if !plan.extras.isEmpty {
                Section("Also Done Today") {
                    ForEach(plan.extras) { item in
                        row(item, tint: item.kind == .review ? .teal : item.track.tint)
                    }
                }
            }

            if store.catalog.tracks.isEmpty {
                contentMissing
            } else if plan.items.isEmpty {
                everythingStudied
            }
        }
    }
    #endif

    var reviewFooter: String {
        "Recall each one from memory first, then check and grade yourself. Got It moves it to a longer interval (1, 4, 10, 25, 60 days), Partly repeats it, Missed brings it back tomorrow. Deep-dive lectures join when you grade their answers Partly or Missed."
    }

    var contentMissing: some View {
        ContentUnavailableView("Study Content Missing", systemImage: "exclamationmark.triangle",
                               description: Text("The bundled Markdown files couldn't be read."))
    }

    var everythingStudied: some View {
        ContentUnavailableView("Everything Studied", systemImage: "checkmark.seal",
                               description: Text("You've finished every \(store.language?.name ?? "") track. Reviews will keep showing up here when they're due."))
    }

    func header(_ plan: DayPlan) -> some View {
        HStack(spacing: 18) {
            ZStack {
                ProgressRing(progress: plan.progress, lineWidth: 11, tint: plan.isComplete ? .green : .accentColor)
                // Inner ring: the few minutes that keep the streak.
                ProgressRing(progress: streakProgress(plan), lineWidth: 6, tint: .orange)
                    .padding(15)
                VStack(spacing: 0) {
                    Text("\(Int((plan.progress * 100).rounded()))%")
                        .font(.title3.weight(.bold))
                        .monospacedDigit()
                    Text("\(plan.doneCount)/\(plan.items.count)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 96, height: 96)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Today's plan \(Int((plan.progress * 100).rounded())) percent done")

            VStack(alignment: .leading, spacing: 6) {
                Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                    .font(.headline)
                Text("\(formatMinutes(plan.doneMinutes)) of \(formatMinutes(plan.plannedMinutes))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                StreakSummary(status: store.streakStatus, minimum: streakMinimum(plan))
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 6)
    }

    private func streakMinimum(_ plan: DayPlan) -> Int {
        max(1, min(preferences.plan.streakMinimumMinutes, plan.plannedMinutes > 0 ? plan.plannedMinutes : .max))
    }

    private func streakProgress(_ plan: DayPlan) -> Double {
        store.streakStatus.todayCounts ? 1 : min(1, Double(plan.doneMinutes) / Double(streakMinimum(plan)))
    }

    var skillsLabel: some View {
        let unlocked = store.skills.filter(\.isUnlocked).count
        let next = store.skills.filter { !$0.isUnlocked }.max { $0.fraction < $1.fraction }
        return HStack(spacing: 12) {
            Image(systemName: "wrench.and.screwdriver.fill")
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(Color.purple.gradient, in: RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 2) {
                Text("Skills & Career").font(.subheadline.weight(.semibold))
                if let next {
                    Text("Next: \(next.skill.headline)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                } else {
                    Text("\(unlocked) skills unlocked").font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }

    var completeBanner: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Today's goal is done", systemImage: "checkmark.seal.fill")
                .font(.headline)
                .foregroundStyle(.green)
            Text("Studying ahead is fine: anything you finish now comes off tomorrow's plan.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            ForEach(TrackKind.scheduled.compactMap { store.track($0) }) { track in
                if let next = store.nextUnit(in: track) {
                    UnitLink(route: UnitRoute(unitID: next.id)) {
                        Label("Next in \(track.title): \(next.displayTitle)", systemImage: track.systemImage)
                            .font(.subheadline)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }

    func footer(for kind: TrackKind) -> String {
        let name = store.language?.name ?? ""
        return switch kind {
        case .intro: preferences.plan.introFirst
            ? "Lessons from the \(name) introduction. Until it's finished, it gets all of the new-material time (change this in Settings)."
            : "Lessons from the \(name) introduction."
        case .deepDive: "Lectures on how \(name) works underneath."
        case .interview: "New interview sections. Answer each question out loud before opening the model answer."
        case .cheatsheet: ""
        }
    }

    #if os(iOS)
    @ViewBuilder
    private func planSection(_ title: String, footer: String, items: [PlanItem], tint: Color) -> some View {
        if !items.isEmpty {
            Section {
                ForEach(items) { item in row(item, tint: tint) }
            } header: {
                HStack {
                    Text(title)
                    Spacer()
                    Text(formatMinutes(items.reduce(0) { $0 + $1.minutes }))
                        .monospacedDigit()
                }
            } footer: {
                Text(footer)
            }
        }
    }
    #endif

    @ViewBuilder
    func row(_ item: PlanItem, tint: Color) -> some View {
        if let unit = store.catalog.unit(item.unitID) {
            HStack(spacing: 12) {
                CheckButton(isDone: store.isDone(item), tint: tint) {
                    withAnimation(.snappy) { store.toggle(item) }
                }
                UnitLink(route: UnitRoute(unitID: unit.id, review: item.kind == .review)) {
                    HStack {
                        UnitTitle(unit: unit, showGroup: true)
                            .opacity(store.isDone(item) ? 0.6 : 1)
                        Spacer(minLength: 8)
                        Text("\(item.minutes) min")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
}
