import Foundation

/// How well you remembered something, graded by yourself (answers, reviews, mock interviews,
/// flashcards) or by the app (exercises: right is `got`, wrong is `missed`).
public enum RecallGrade: String, Codable, Sendable, CaseIterable, Comparable {
    case missed
    case partly
    case got

    private var rank: Int {
        switch self {
        case .missed: 0
        case .partly: 1
        case .got: 2
        }
    }

    public static func < (lhs: RecallGrade, rhs: RecallGrade) -> Bool { lhs.rank < rhs.rank }

    public var title: String {
        switch self {
        case .missed: "Missed"
        case .partly: "Partly"
        case .got: "Got It"
        }
    }

    public var systemImage: String {
        switch self {
        case .missed: "xmark.circle"
        case .partly: "circle.lefthalf.filled"
        case .got: "checkmark.circle"
        }
    }
}

/// Where a grade came from.
public enum RecallSource: String, Codable, Sendable, CaseIterable {
    /// The lecture's model answers ("How did you do?").
    case answers
    /// A spaced review of a unit.
    case review
    /// A multiple-choice exercise, graded by the app.
    case exercise
    /// A mock-interview question.
    case interview
    /// A flashcard. Cards have their own schedule and don't move lectures.
    case card

    /// Whether the grade counts toward the unit's review schedule.
    public var schedulesUnit: Bool { self != .card }
}

/// One grade. Stored in SwiftData and synced through iCloud alongside study events.
public struct RecallEvent: Codable, Sendable, Hashable {
    /// What was graded: the unit itself, or a card, question or exercise inside it.
    public var itemID: String
    /// The unit the item belongs to.
    public var unitID: String
    public var source: RecallSource
    public var grade: RecallGrade
    public var date: Date

    public init(itemID: String, unitID: String, source: RecallSource, grade: RecallGrade, date: Date) {
        self.itemID = itemID
        self.unitID = unitID
        self.source = source
        self.grade = grade
        self.date = date
    }
}

/// Where a unit or card is in its spaced-repetition schedule.
public struct RecallState: Sendable, Equatable {
    /// Index into the interval list: how many successful recalls in a row.
    public var stage: Int
    /// The last day it was studied, reviewed or graded.
    public var last: Day
    /// Whether it is scheduled at all. Interview sections always are once studied; deep-dive
    /// lectures join when you grade yourself "Partly" or "Missed".
    public var isActive: Bool

    /// Applies one day's outcome: "Got it" moves to the next interval, "Partly" repeats the
    /// current one, "Missed" starts over at the first.
    mutating func apply(_ grade: RecallGrade, on day: Day) {
        switch grade {
        case .got:
            if isActive { stage += 1 }
        case .partly:
            isActive = true
        case .missed:
            isActive = true
            stage = 0
        }
        last = day
    }

    /// The day it is due again, or nil when it isn't scheduled or has finished every interval.
    public func dueDay(intervals: [Int], calendar: Calendar = .current) -> Day? {
        guard isActive, stage < intervals.count else { return nil }
        return last.adding(intervals[stage], calendar: calendar)
    }
}
