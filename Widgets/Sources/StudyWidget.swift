import StudyCore
import SwiftUI
import WidgetKit

@main
struct StudyWidgets: WidgetBundle {
    var body: some Widget {
        TodayWidget()
        #if os(iOS)
        StudySessionLiveActivity()
        #endif
    }
}

struct TodayEntry: TimelineEntry {
    let date: Date
    let day: StudySnapshot.DayEntry?
    let languageName: String
    let progress: [StudySnapshot.TrackProgress]
}

/// Reads the plan the app wrote to the shared App Group container: one entry per day,
/// switching at midnight, so the widget is right even if the app isn't opened.
struct TodayProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayEntry { entry(StudySnapshot.placeholder, at: .now) }

    func getSnapshot(in context: Context, completion: @escaping (TodayEntry) -> Void) {
        completion(entry(context.isPreview ? .placeholder : (SharedStore.read() ?? .placeholder), at: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayEntry>) -> Void) {
        guard let snapshot = SharedStore.read() else {
            completion(Timeline(entries: [TodayEntry(date: .now, day: nil, languageName: "", progress: [])],
                                policy: .after(.now.addingTimeInterval(3600))))
            return
        }
        let today = Day.today()
        var entries = [entry(snapshot, at: .now)]
        for day in snapshot.days where day.day > today {
            entries.append(entry(snapshot, at: day.day.startDate()))
        }
        completion(Timeline(entries: Array(entries.prefix(8)), policy: .atEnd))
    }

    private func entry(_ snapshot: StudySnapshot, at date: Date) -> TodayEntry {
        // The placeholder's single day stands in for any date.
        let day = snapshot.entry(for: Day(date)) ?? (snapshot.days.count == 1 ? snapshot.days.first : nil)
        return TodayEntry(date: date, day: day, languageName: snapshot.languageName, progress: snapshot.progress)
    }
}

struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TodayWidget", provider: TodayProvider()) { entry in
            TodayWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Today's Study")
        .description("Your daily study plan, streak and progress.")
        .supportedFamilies(families)
    }

    private var families: [WidgetFamily] {
        #if os(iOS)
        [.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular]
        #else
        [.systemSmall, .systemMedium, .systemLarge]
        #endif
    }
}

struct TodayWidgetView: View {
    let entry: TodayEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            if let day = entry.day {
                switch family {
                case .systemSmall: small(day)
                case .systemMedium: medium(day)
                case .systemLarge: large(day)
                #if os(iOS)
                case .accessoryCircular: circular(day)
                case .accessoryRectangular: rectangular(day)
                #endif
                default: small(day)
                }
            } else {
                VStack(spacing: 6) {
                    Image(systemName: "graduationcap")
                        .font(.title)
                    Text("Open Coding Academy to plan today.")
                        .font(.caption)
                        .multilineTextAlignment(.center)
                }
                .foregroundStyle(.secondary)
            }
        }
        .widgetURL(URL(string: "codingacademy://today"))
    }

    // MARK: Families

    private func small(_ day: StudySnapshot.DayEntry) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                ring(day, size: 54, line: 7)
                Spacer()
                streak(day)
            }
            Spacer(minLength: 0)
            Text(day.isComplete ? "Goal done" : "\(remaining(day)) min left")
                .font(.headline)
            Text(day.streakKept || day.streak == 0 ? "\(day.items.filter(\.isDone).count) of \(day.items.count) items"
                                                   : "\(day.streakMinimum) min keeps streak")
                .font(.caption)
                .foregroundStyle(day.streakAtRisk ? .orange : .secondary)
        }
    }

    private func medium(_ day: StudySnapshot.DayEntry) -> some View {
        HStack(spacing: 14) {
            VStack(spacing: 8) {
                ring(day, size: 64, line: 8)
                streak(day)
            }
            VStack(alignment: .leading, spacing: 6) {
                ForEach(day.items.prefix(3)) { item in itemRow(item) }
                if day.items.count > 3 {
                    Text("+\(day.items.count - 3) more").font(.caption2).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
    }

    private func large(_ day: StudySnapshot.DayEntry) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                ring(day, size: 58, line: 7)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Today's \(entry.languageName) Study").font(.headline)
                    Text(day.isComplete ? "Goal done 🎉" : "\(day.doneMinutes) of \(day.plannedMinutes) min")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(streakLine(day))
                        .font(.caption)
                        .foregroundStyle(day.streakAtRisk ? .orange : .secondary)
                }
                Spacer()
                streak(day)
            }
            Divider()
            VStack(alignment: .leading, spacing: 8) {
                ForEach(day.items.prefix(5)) { item in itemRow(item) }
            }
            Spacer(minLength: 0)
            ForEach(entry.progress) { track in
                trackBar(track.kind.title, track.fraction, tint(track.kind))
            }
        }
    }

    #if os(iOS)
    private func circular(_ day: StudySnapshot.DayEntry) -> some View {
        Gauge(value: day.progress) {
            Image(systemName: "graduationcap")
        } currentValueLabel: {
            Text("\(Int((day.progress * 100).rounded()))")
        }
        .gaugeStyle(.accessoryCircularCapacity)
    }

    private func rectangular(_ day: StudySnapshot.DayEntry) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Label(day.isComplete ? "Study goal done" : "\(remaining(day)) min to study", systemImage: "graduationcap")
                .font(.headline)
            if let next = day.items.first(where: { !$0.isDone }) {
                Text(next.label.isEmpty ? next.title : "\(next.label) · \(next.title)").lineLimit(1)
            }
            Text(streakLine(day)).font(.caption)
        }
    }
    #endif

    // MARK: Parts

    private func remaining(_ day: StudySnapshot.DayEntry) -> Int {
        day.items.filter { !$0.isDone }.reduce(0) { $0 + $1.minutes }
    }

    private func ring(_ day: StudySnapshot.DayEntry, size: CGFloat, line: CGFloat) -> some View {
        ZStack {
            Circle().stroke(Color.accentColor.opacity(0.2), lineWidth: line)
            Circle()
                .trim(from: 0, to: max(0.001, day.progress))
                .stroke(day.isComplete ? Color.green : Color.accentColor, style: StrokeStyle(lineWidth: line, lineCap: .round))
                .rotationEffect(.degrees(-90))
            // Inner ring: the few minutes that keep the streak.
            Group {
                Circle().stroke(Color.orange.opacity(0.18), lineWidth: line * 0.55)
                Circle()
                    .trim(from: 0, to: max(0.001, streakProgress(day)))
                    .stroke(Color.orange, style: StrokeStyle(lineWidth: line * 0.55, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .padding(line * 1.4)
            Text("\(Int((day.progress * 100).rounded()))%")
                .font(.system(size: size * 0.24, weight: .bold))
                .monospacedDigit()
        }
        .frame(width: size, height: size)
    }

    private func streakProgress(_ day: StudySnapshot.DayEntry) -> Double {
        day.streakKept ? 1 : min(1, Double(day.doneMinutes) / Double(max(day.streakMinimum, 1)))
    }

    private func streak(_ day: StudySnapshot.DayEntry) -> some View {
        VStack(alignment: .trailing, spacing: 2) {
            Label("\(day.streak)", systemImage: day.streakKept ? "flame.fill" : "flame")
                .font(.caption.weight(.semibold))
                .foregroundStyle(day.streak > 0 || day.streakKept ? .orange : .secondary)
            if day.freezes > 0 {
                Label("\(day.freezes)", systemImage: "snowflake")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.cyan)
            }
        }
    }

    private func streakLine(_ day: StudySnapshot.DayEntry) -> String {
        if day.streakKept { return "🔥 \(day.streak)-day streak, kept today" }
        if day.streak == 0 { return "\(day.streakMinimum) min starts a streak" }
        return "🔥 \(day.streak) days · \(day.streakMinimum) min keeps it"
    }

    private func itemRow(_ item: StudySnapshot.Item) -> some View {
        Link(destination: URL(string: "codingacademy://unit/\(item.unitID)")!) {
            HStack(spacing: 6) {
                Image(systemName: item.isDone ? "checkmark.circle.fill" : (item.kind == .review ? "arrow.triangle.2.circlepath" : "circle"))
                    .foregroundStyle(item.isDone ? Color.green : tint(item))
                    .font(.caption)
                VStack(alignment: .leading, spacing: 0) {
                    Text(item.title)
                        .font(.caption.weight(.medium))
                        .lineLimit(1)
                        .strikethrough(item.isDone)
                    Text("\(item.label.isEmpty ? "" : item.label + " · ")\(item.minutes) min")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func tint(_ item: StudySnapshot.Item) -> Color {
        item.kind == .review ? .teal : tint(item.track.kind)
    }

    /// Same colours as the app (TrackKind.tint lives in the app target).
    private func tint(_ kind: TrackKind) -> Color {
        switch kind {
        case .intro: .green
        case .cheatsheet: .blue
        case .interview: .orange
        case .deepDive: .indigo
        }
    }

    private func trackBar(_ title: String, _ fraction: Double, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(title)
                Spacer()
                Text("\(Int((fraction * 100).rounded()))%").monospacedDigit()
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
            ProgressView(value: fraction).tint(color)
        }
    }
}
