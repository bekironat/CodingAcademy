import Foundation

/// What the widget shows: today's plan and the next few days', computed by the app.
/// Later days assume nothing more is studied today; the app rewrites the snapshot after every change.
public struct StudySnapshot: Codable, Sendable, Hashable {
    public struct Item: Codable, Sendable, Hashable, Identifiable {
        public var unitID: String
        public var track: Track
        public var kind: StudyKind
        public var label: String
        public var title: String
        public var minutes: Int
        public var isDone: Bool
        public var id: String { "\(kind.rawValue):\(unitID)" }
    }

    public struct DayEntry: Codable, Sendable, Hashable {
        public var day: Day
        public var items: [Item]
        public var plannedMinutes: Int
        public var doneMinutes: Int
        public var streak: Int
        public var isComplete: Bool

        public var progress: Double {
            plannedMinutes == 0 ? 0 : min(1, Double(items.filter(\.isDone).reduce(0) { $0 + $1.minutes }) / Double(plannedMinutes))
        }
    }

    /// Share of a scheduled track that is done.
    public struct TrackProgress: Codable, Sendable, Hashable, Identifiable {
        public var kind: TrackKind
        public var fraction: Double
        public var id: TrackKind { kind }
    }

    public var generatedAt: Date
    /// The language the plan is for: "Rust".
    public var languageName: String
    public var days: [DayEntry]
    public var progress: [TrackProgress]

    public init(generatedAt: Date, languageName: String, days: [DayEntry], progress: [TrackProgress]) {
        self.generatedAt = generatedAt
        self.languageName = languageName
        self.days = days
        self.progress = progress
    }

    public func entry(for day: Day) -> DayEntry? { days.first(where: { $0.day == day }) }

    public static let placeholder: StudySnapshot = {
        let intro = Track(language: "rust", kind: .intro)
        let interview = Track(language: "rust", kind: .interview)
        return StudySnapshot(
            generatedAt: .now,
            languageName: "Rust",
            days: [DayEntry(day: .today(), items: [
                Item(unitID: "rust/intro/lesson-04", track: intro, kind: .learn, label: "Lesson 04",
                     title: "Ownership", minutes: 24, isDone: true),
                Item(unitID: "rust/intro/lesson-05", track: intro, kind: .learn, label: "Lesson 05",
                     title: "Borrowing and references", minutes: 22, isDone: false),
                Item(unitID: "rust/interview/ownership-and-moves", track: interview, kind: .review, label: "§1",
                     title: "Ownership and moves", minutes: 4, isDone: false),
            ], plannedMinutes: 50, doneMinutes: 24, streak: 6, isComplete: false)],
            progress: [TrackProgress(kind: .intro, fraction: 0.25), TrackProgress(kind: .deepDive, fraction: 0),
                       TrackProgress(kind: .interview, fraction: 0.1)])
    }()
}

extension Planner {
    public func snapshot(today: Day, days count: Int = 8, log: StudyLog, languageName: String,
                         now: Date = .now) -> StudySnapshot {
        let entries = (0..<count).map { offset -> StudySnapshot.DayEntry in
            let day = today.adding(offset, calendar: calendar)
            let p = plan(for: day, log: log)
            let items = p.items.compactMap { item -> StudySnapshot.Item? in
                guard let unit = catalog.unit(item.unitID) else { return nil }
                return StudySnapshot.Item(unitID: unit.id, track: unit.track, kind: item.kind, label: unit.label,
                                          title: unit.title, minutes: item.minutes, isDone: item.isDone)
            }
            return StudySnapshot.DayEntry(day: day, items: items, plannedMinutes: p.plannedMinutes,
                                          doneMinutes: p.doneMinutes, streak: streak(on: day, log: log),
                                          isComplete: p.isComplete)
        }
        let progress = TrackKind.scheduled.compactMap { kind -> StudySnapshot.TrackProgress? in
            let track = Track(language: settings.language, kind: kind)
            guard !catalog[track].studyUnits.isEmpty else { return nil }
            return .init(kind: kind, fraction: forecast(for: track, today: today, log: log).fraction)
        }
        return StudySnapshot(generatedAt: now, languageName: languageName, days: entries, progress: progress)
    }
}

/// Shared between the app and its widget.
public enum SharedStore {
    public static let appGroup = "group.app.codingacademy.CodingAcademy"
    static let fileName = "snapshot.json"

    public static var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)
    }

    public static func write(_ snapshot: StudySnapshot) throws {
        guard let url = containerURL?.appendingPathComponent(fileName) else { return }
        let encoder = JSONEncoder()
        try encoder.encode(snapshot).write(to: url, options: .atomic)
    }

    public static func read() -> StudySnapshot? {
        guard let url = containerURL?.appendingPathComponent(fileName),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(StudySnapshot.self, from: data)
    }
}
