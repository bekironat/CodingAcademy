import Charts
import StudyCore
import SwiftUI

struct StatsView: View {
    @Environment(StudyStore.self) private var store
    @Environment(Preferences.self) private var preferences

    private let columns = [GridItem(.adaptive(minimum: 150), spacing: 12)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                LazyVGrid(columns: columns, spacing: 12) {
                    StatTile(title: "Current Streak", value: days(store.streak), systemImage: "flame.fill", tint: .orange)
                    StatTile(title: "Best Streak", value: days(store.bestStreak), systemImage: "trophy.fill", tint: .yellow)
                    StatTile(title: "Streak Freezes", value: "\(store.streakStatus.freezes) of \(StreakRules.maxFreezes)", systemImage: "snowflake", tint: .cyan)
                    StatTile(title: "Time Studied", value: formatMinutes(store.totalMinutesStudied), systemImage: "clock.fill", tint: .accentColor)
                    StatTile(title: "Reviews Done", value: "\(reviewCount)", systemImage: "arrow.triangle.2.circlepath", tint: .teal)
                }

                Text(freezeNote)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if !store.skills.isEmpty {
                    NavigationLink(value: AppRoute.skills) {
                        HStack(spacing: 14) {
                            Image(systemName: "wrench.and.screwdriver.fill")
                                .font(.title3)
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                                .background(Color.purple.gradient, in: RoundedRectangle(cornerRadius: 10))
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Skills & Career").font(.headline)
                                Text("\(store.skills.filter(\.isUnlocked).count) of \(store.skills.count) skills unlocked · what you can build and where it leads")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.leading)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                        }
                        .padding(14)
                        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }

                section("Badges · \(store.badges.filter(\.isEarned).count) of \(store.badges.count)") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 12, alignment: .top)], spacing: 16) {
                        ForEach(store.badges.sorted { $0.isEarned && !$1.isEarned }) { BadgeTile(badge: $0) }
                    }
                }

                section("Tracks") {
                    VStack(spacing: 12) {
                        ForEach(TrackKind.scheduled.compactMap { store.track($0) }) { track in
                            if let forecast = store.forecasts[track] { trackCard(track, forecast) }
                        }
                    }
                }

                section("Last 14 Days") { minutesChart }

                section("Last 12 Weeks") {
                    VStack(alignment: .leading, spacing: 8) {
                        heatmap
                        HStack(spacing: 14) {
                            legend("Goal met", .green)
                            legend("Streak kept", .green.opacity(0.55))
                            legend("Some study", .green.opacity(0.25))
                            legend("Freeze", .cyan)
                            legend("No study", Color.secondary.opacity(0.15))
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                }

                ForEach(TrackKind.scheduled.compactMap { store.track($0) }) { track in
                    section(store.title(of: track)) { groupList(track) }
                }
            }
            .padding()
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle(store.language.map { "Progress · \($0.name)" } ?? "Progress")
    }

    private func days(_ n: Int) -> String { n == 1 ? "1 day" : "\(n) days" }

    private var freezeNote: String {
        let status = store.streakStatus
        let base = "A day counts toward your streak once you study \(preferences.plan.streakMinimumMinutes) minutes, finish the plan, or grade \(StreakRules.practiceItems) practice items. Every \(StreakRules.freezeEvery) days of study earn a streak freeze (up to \(StreakRules.maxFreezes)), which covers a missed day by itself."
        guard status.daysToNextFreeze > 0 else { return base }
        return base + " Next freeze in \(status.daysToNextFreeze) \(status.daysToNextFreeze == 1 ? "day" : "days") of study."
    }

    private var reviewCount: Int { store.log.reviewDays.values.reduce(0) { $0 + $1.count } }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.title3.weight(.semibold))
            content()
        }
    }

    private func trackCard(_ track: Track, _ forecast: TrackForecast) -> some View {
        HStack(spacing: 16) {
            ZStack {
                ProgressRing(progress: forecast.fraction, lineWidth: 8, tint: track.tint)
                Text("\(Int((forecast.fraction * 100).rounded()))%")
                    .font(.caption.weight(.bold))
                    .monospacedDigit()
            }
            .frame(width: 58, height: 58)
            VStack(alignment: .leading, spacing: 4) {
                Label(store.title(of: track), systemImage: track.systemImage).font(.headline)
                Text("\(forecast.doneUnits) of \(forecast.totalUnits) \(track.kind.unitNoun) · \(formatMinutes(forecast.remainingMinutes)) left")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if let finish = forecast.finishDay {
                    Text("At your current pace you'll finish \(finish.relativeName == "today" || finish.relativeName == "tomorrow" ? finish.relativeName : "on " + finish.formatted(.dateTime.day().month(.wide).year()))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14))
    }

    private var minutesChart: some View {
        let history = store.history(days: 14)
        return Chart {
            ForEach(history) { day in
                BarMark(x: .value("Day", day.day.date, unit: .day), y: .value("Minutes", day.doneMinutes))
                    .foregroundStyle(day.goalMet ? Color.green : Color.accentColor.opacity(0.6))
                    .cornerRadius(3)
            }
            RuleMark(y: .value("Goal", preferences.plan.dailyMinutes))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                .foregroundStyle(.secondary)
                .annotation(position: .top, alignment: .leading) {
                    Text("Goal \(preferences.plan.dailyMinutes) min").font(.caption2).foregroundStyle(.secondary)
                }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: 2)) { _ in
                AxisValueLabel(format: .dateTime.day().month(.narrow))
            }
        }
        .frame(height: 180)
    }

    private var heatmap: some View {
        let calendar = Calendar.current
        let today = store.today
        // Start on the first weekday, 11 full weeks before this one.
        let weekday = calendar.component(.weekday, from: today.date)
        let offset = (weekday - calendar.firstWeekday + 7) % 7
        let start = today.adding(-(offset + 7 * 11))
        let history = store.planner.history(from: start, through: today, log: store.log)
        let rows = Array(repeating: GridItem(.fixed(14), spacing: 3), count: 7)
        return LazyHGrid(rows: rows, spacing: 3) {
            ForEach(history) { day in
                RoundedRectangle(cornerRadius: 3)
                    .fill(color(for: day))
                    .frame(width: 14, height: 14)
                    .help("\(day.day.formatted(.dateTime.day().month())): \(day.doneMinutes) min")
            }
        }
        .frame(height: 7 * 14 + 6 * 3)
    }

    private func color(for day: DaySummary) -> Color {
        if day.goalMet { return .green }
        if day.studied { return .green.opacity(0.55) }
        if day.frozen { return .cyan }
        if day.doneMinutes > 0 { return .green.opacity(0.25) }
        return Color.secondary.opacity(0.15)
    }

    private func legend(_ title: String, _ color: Color) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 10, height: 10)
            Text(title)
        }
    }

    private func groupList(_ track: Track) -> some View {
        VStack(spacing: 10) {
            ForEach(store.catalog[track].groups) { group in
                let progress = store.groupProgress(group)
                if progress.total > 0 {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text([group.label, group.title].filter { !$0.isEmpty }.joined(separator: " · "))
                                .font(.subheadline)
                            Spacer()
                            Text("\(progress.done)/\(progress.total)")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        ProgressView(value: Double(progress.done), total: Double(progress.total))
                            .tint(track.tint)
                    }
                }
            }
        }
    }
}
