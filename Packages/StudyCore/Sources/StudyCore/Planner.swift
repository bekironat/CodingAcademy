import Foundation

/// How the daily hour is spent. Synced between devices.
public struct PlanSettings: Codable, Sendable, Equatable {
    /// The language the daily plan is for (an ID from the content manifest).
    public var language: String
    /// Total study time per day.
    public var dailyMinutes: Int
    /// Relative share of new-material time for each scheduled track. Only the ratios matter.
    public var introWeight: Double
    public var deepDiveWeight: Double
    public var interviewWeight: Double
    /// Give all new-material time to the introduction until it is finished.
    public var introFirst: Bool
    /// Time set aside for spaced reviews: interview sections you've studied, and deep-dive
    /// lectures you graded "Partly" or "Missed".
    public var reviewMinutes: Int
    public var reviewsEnabled: Bool

    public init(language: String = "rust", dailyMinutes: Int = 60, introWeight: Double = 0.4,
                deepDiveWeight: Double = 0.35, interviewWeight: Double = 0.25, introFirst: Bool = true,
                reviewMinutes: Int = 10, reviewsEnabled: Bool = true) {
        self.language = language
        self.dailyMinutes = dailyMinutes
        self.introWeight = introWeight
        self.deepDiveWeight = deepDiveWeight
        self.interviewWeight = interviewWeight
        self.introFirst = introFirst
        self.reviewMinutes = reviewMinutes
        self.reviewsEnabled = reviewsEnabled
    }

    public static let `default` = PlanSettings()

    private enum CodingKeys: String, CodingKey {
        case language, dailyMinutes, introWeight, deepDiveWeight, interviewWeight, introFirst, reviewMinutes, reviewsEnabled
    }

    /// Missing keys keep their defaults, so settings saved by an older version still load.
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = PlanSettings.default
        language = try c.decodeIfPresent(String.self, forKey: .language) ?? d.language
        dailyMinutes = try c.decodeIfPresent(Int.self, forKey: .dailyMinutes) ?? d.dailyMinutes
        introWeight = try c.decodeIfPresent(Double.self, forKey: .introWeight) ?? d.introWeight
        deepDiveWeight = try c.decodeIfPresent(Double.self, forKey: .deepDiveWeight) ?? d.deepDiveWeight
        interviewWeight = try c.decodeIfPresent(Double.self, forKey: .interviewWeight) ?? d.interviewWeight
        introFirst = try c.decodeIfPresent(Bool.self, forKey: .introFirst) ?? d.introFirst
        reviewMinutes = try c.decodeIfPresent(Int.self, forKey: .reviewMinutes) ?? d.reviewMinutes
        reviewsEnabled = try c.decodeIfPresent(Bool.self, forKey: .reviewsEnabled) ?? d.reviewsEnabled
    }

    var effectiveReviewMinutes: Int { reviewsEnabled ? min(max(reviewMinutes, 0), dailyMinutes) : 0 }

    public func weight(for kind: TrackKind) -> Double {
        switch kind {
        case .intro: introWeight
        case .deepDive: deepDiveWeight
        case .interview: interviewWeight
        case .cheatsheet: 0
        }
    }

    public mutating func setWeight(_ value: Double, for kind: TrackKind) {
        switch kind {
        case .intro: introWeight = value
        case .deepDive: deepDiveWeight = value
        case .interview: interviewWeight = value
        case .cheatsheet: break
        }
    }

    /// Minutes left for new material once `used` minutes (or the review allowance) go to reviews.
    public func newMinutes(reviewMinutes used: Int? = nil) -> Int {
        max(0, dailyMinutes - (used ?? effectiveReviewMinutes))
    }

    /// New-material minutes per track. `active` are the tracks that still have something to
    /// study: a finished track hands its time to the others in proportion to their weights.
    /// While the introduction is active and `introFirst` is on, it gets all of the time.
    public func budgets(reviewMinutes used: Int? = nil,
                        active: Set<TrackKind> = Set(TrackKind.scheduled),
                        respectIntroFirst: Bool = true) -> [TrackKind: Int] {
        let total = newMinutes(reviewMinutes: used)
        let kinds = TrackKind.scheduled.filter { active.contains($0) }
        guard !kinds.isEmpty else { return [:] }
        if respectIntroFirst, introFirst, kinds.contains(.intro) { return [.intro: total] }
        var weights = kinds.map { max(weight(for: $0), 0) }
        if weights.reduce(0, +) <= 0 { weights = kinds.map { _ in 1 } }
        let sum = weights.reduce(0, +)
        var result: [TrackKind: Int] = [:]
        var given = 0
        for (index, kind) in kinds.enumerated() {
            let share = index == kinds.count - 1 ? total - given : Int((Double(total) * weights[index] / sum).rounded())
            result[kind] = max(0, share)
            given += max(0, share)
        }
        return result
    }

    /// A track's share of a normal day with every track still running (for Settings).
    public func budget(for kind: TrackKind) -> Int {
        budgets(respectIntroFirst: false)[kind] ?? 0
    }
}

public enum StudyKind: String, Codable, Sendable, Hashable {
    /// First pass through a unit.
    case learn
    /// Spaced re-read of a unit studied earlier.
    case review
}

/// A completion the user recorded. Stored in SwiftData and synced through iCloud.
public struct StudyEvent: Codable, Sendable, Hashable {
    public var unitID: String
    public var kind: StudyKind
    public var date: Date

    public init(unitID: String, kind: StudyKind, date: Date) {
        self.unitID = unitID
        self.kind = kind
        self.date = date
    }
}

/// Events indexed by unit and day. Duplicates (for example from two devices) collapse.
public struct StudyLog: Sendable {
    public private(set) var learnedDay: [String: Day] = [:]
    public private(set) var reviewDays: [String: [Day]] = [:]
    public private(set) var firstDay: Day?
    /// Unit → day → the lowest grade that day from anything that schedules the unit
    /// (its answers, a review, its exercises, its interview questions).
    public private(set) var unitGrades: [String: [Day: RecallGrade]] = [:]
    /// Item (card, question, exercise) → its grades, one per day (the last that day), oldest first.
    public private(set) var itemGrades: [String: [(day: Day, grade: RecallGrade)]] = [:]
    /// Unit → item IDs graded in it, by source.
    private var gradedItems: [String: [RecallSource: Set<String>]] = [:]

    public init(events: [StudyEvent], recalls: [RecallEvent] = [], calendar: Calendar = .current) {
        var reviews: [String: Set<Day>] = [:]
        for event in events {
            let day = Day(event.date, calendar: calendar)
            if firstDay.map({ day < $0 }) ?? true { firstDay = day }
            switch event.kind {
            case .learn:
                if learnedDay[event.unitID].map({ day < $0 }) ?? true { learnedDay[event.unitID] = day }
            case .review:
                reviews[event.unitID, default: []].insert(day)
            }
        }
        reviewDays = reviews.mapValues { $0.sorted() }

        var items: [String: [Day: RecallGrade]] = [:]
        for recall in recalls.sorted(by: { $0.date < $1.date }) {
            let day = Day(recall.date, calendar: calendar)
            if recall.source.schedulesUnit {
                unitGrades[recall.unitID, default: [:]][day] = min(unitGrades[recall.unitID]?[day] ?? .got, recall.grade)
            }
            if recall.itemID != recall.unitID {
                items[recall.itemID, default: [:]][day] = recall.grade      // later grades that day win
                gradedItems[recall.unitID, default: [:]][recall.source, default: []].insert(recall.itemID)
            }
        }
        itemGrades = items.mapValues { $0.sorted { $0.key < $1.key }.map { (day: $0.key, grade: $0.value) } }
    }

    public func isLearned(_ unitID: String, before day: Day? = nil) -> Bool {
        guard let learned = learnedDay[unitID] else { return false }
        return day.map { learned < $0 } ?? true
    }

    func reviews(of unitID: String, before day: Day) -> [Day] {
        (reviewDays[unitID] ?? []).filter { $0 < day }
    }

    func didReview(_ unitID: String, on day: Day) -> Bool {
        reviewDays[unitID]?.contains(day) ?? false
    }

    /// The unit's lowest grade on `day`, if it was graded.
    public func grade(of unitID: String, on day: Day) -> RecallGrade? {
        unitGrades[unitID]?[day]
    }

    /// The last grade an item (card, question, exercise) received, and when.
    public func lastGrade(ofItem itemID: String) -> (day: Day, grade: RecallGrade)? {
        itemGrades[itemID]?.last
    }

    /// Items of `source` graded in a unit.
    public func gradedItems(in unitID: String, source: RecallSource) -> Set<String> {
        gradedItems[unitID]?[source] ?? []
    }

    /// Where a unit stands in its review schedule, from everything recorded before `day`.
    ///
    /// Each day after the unit was first studied counts once: its grade if it was graded
    /// (the lowest, if graded more than once), otherwise "Got it" if it was reviewed. A grade
    /// on the day it was studied counts too, so a lecture you couldn't answer comes back the
    /// next day. Interview sections are always scheduled once studied; other units (deep-dive
    /// lectures) join when graded "Partly" or "Missed". Nil when the unit wasn't studied before `day`.
    public func reviewState(of unit: StudyUnit, before day: Day) -> RecallState? {
        guard let learned = learnedDay[unit.id], learned < day else { return nil }
        var state = RecallState(stage: 0, last: learned, isActive: unit.track.kind.isReviewed)
        let grades = unitGrades[unit.id] ?? [:]
        let days = Set(reviews(of: unit.id, before: day)).union(grades.keys.filter { $0 >= learned && $0 < day })
        for outcomeDay in days.sorted() {
            state.apply(grades[outcomeDay] ?? .got, on: outcomeDay)
        }
        return state
    }
}

public struct PlanItem: Codable, Sendable, Hashable, Identifiable {
    public var unitID: String
    public var track: Track
    public var kind: StudyKind
    public var minutes: Int
    public var isDone: Bool

    public var id: String { "\(kind.rawValue):\(unitID)" }

    public init(unitID: String, track: Track, kind: StudyKind, minutes: Int, isDone: Bool) {
        self.unitID = unitID
        self.track = track
        self.kind = kind
        self.minutes = minutes
        self.isDone = isDone
    }
}

/// What to study on one day.
public struct DayPlan: Codable, Sendable, Hashable {
    public var day: Day
    /// The goal: fixed by everything recorded before this day, so it doesn't shift while you work.
    public var items: [PlanItem]
    /// Work done on this day beyond the plan (studying ahead, extra reviews).
    public var extras: [PlanItem]

    public init(day: Day, items: [PlanItem], extras: [PlanItem]) {
        self.day = day
        self.items = items
        self.extras = extras
    }

    public var plannedMinutes: Int { items.reduce(0) { $0 + $1.minutes } }
    public var doneMinutes: Int { (items.filter(\.isDone) + extras).reduce(0) { $0 + $1.minutes } }
    public var doneCount: Int { items.filter(\.isDone).count }
    public var isComplete: Bool { !items.isEmpty && items.allSatisfy(\.isDone) }
    public var progress: Double {
        plannedMinutes == 0 ? 0 : min(1, Double(items.filter(\.isDone).reduce(0) { $0 + $1.minutes }) / Double(plannedMinutes))
    }

    public func items(_ track: TrackKind, _ kind: StudyKind) -> [PlanItem] {
        items.filter { $0.track.kind == track && $0.kind == kind }
    }
}

public struct DaySummary: Sendable, Hashable, Identifiable {
    public var day: Day
    public var plannedMinutes: Int
    public var doneMinutes: Int
    public var goalMet: Bool
    public var id: Day { day }
}

public struct TrackForecast: Sendable, Hashable {
    public var track: Track
    public var doneUnits: Int
    public var totalUnits: Int
    public var remainingMinutes: Int
    /// Nil when the track is finished or gets no daily time.
    public var finishDay: Day?

    public var fraction: Double { totalUnits == 0 ? 0 : Double(doneUnits) / Double(totalUnits) }
}

/// Builds daily plans from the catalog, the settings and what has been studied.
///
/// A day's plan depends only on events recorded *before* that day, so every device computes
/// the same plan and the plan doesn't change as you tick items off.
public struct Planner: Sendable {
    /// Days until the next review, by how many reviews a unit already has.
    public static let reviewIntervals = [1, 4, 10, 25, 60]

    public var catalog: Catalog
    public var settings: PlanSettings
    public var calendar: Calendar

    public init(catalog: Catalog, settings: PlanSettings, calendar: Calendar = .current) {
        self.catalog = catalog
        self.settings = settings
        self.calendar = calendar
    }

    private func track(_ kind: TrackKind) -> Track { Track(language: settings.language, kind: kind) }

    public func plan(for day: Day, log: StudyLog) -> DayPlan {
        // 1. Spaced reviews, most overdue first: interview sections you've studied, and
        //    deep-dive lectures you graded "Partly" or "Missed".
        var reviews: [PlanItem] = []
        let reviewBudget = settings.effectiveReviewMinutes
        if reviewBudget > 0 {
            var due: [(overdue: Int, order: Int, unit: StudyUnit)] = []
            let reviewable = TrackKind.reviewOrder.flatMap { catalog[track($0)].studyUnits }
            for (order, unit) in reviewable.enumerated() {
                guard let state = log.reviewState(of: unit, before: day),
                      let dueDay = state.dueDay(intervals: Self.reviewIntervals, calendar: calendar),
                      dueDay <= day else { continue }
                due.append((dueDay.days(until: day, calendar: calendar), order, unit))
            }
            due.sort { $0.overdue != $1.overdue ? $0.overdue > $1.overdue : $0.order < $1.order }
            var used = 0
            for candidate in due {
                let minutes = candidate.unit.reviewMinutes
                guard reviews.isEmpty || used + minutes <= reviewBudget else { continue }
                reviews.append(PlanItem(unitID: candidate.unit.id, track: candidate.unit.track, kind: .review,
                                        minutes: minutes, isDone: log.didReview(candidate.unit.id, on: day)))
                used += minutes
                if used >= reviewBudget { break }
            }
        }
        let reviewUsed = reviews.reduce(0) { $0 + $1.minutes }

        // 2. New material, in order, per track. Review time that wasn't needed goes to new material,
        //    and a finished track hands its time to the others.
        let remaining = Dictionary(uniqueKeysWithValues: TrackKind.scheduled.map { kind in
            (kind, catalog[track(kind)].studyUnits.filter { !log.isLearned($0.id, before: day) })
        })
        let active = Set(TrackKind.scheduled.filter { !remaining[$0, default: []].isEmpty })
        let budgets = settings.budgets(reviewMinutes: reviewUsed, active: active)

        // Lectures and lessons can't be split. The last track with time in the day fills what's
        // left of it, but always gets at least one unit.
        let newTotal = budgets.values.reduce(0, +)
        let lastKind = TrackKind.scheduled.last { budgets[$0, default: 0] > 0 }
        var items: [PlanItem] = []
        var spent = 0
        for kind in TrackKind.scheduled {
            var budget = Double(budgets[kind, default: 0])
            guard budget > 0 else { continue }
            if kind == lastKind { budget = max(1, Double(newTotal - spent)) }
            var used = 0
            defer { spent += used }
            for unit in remaining[kind, default: []] {
                // Take the next unit when that lands closer to the budget than stopping would.
                guard used == 0 || abs(Double(used + unit.minutes) - budget) < abs(Double(used) - budget) else { break }
                items.append(PlanItem(unitID: unit.id, track: unit.track, kind: .learn, minutes: unit.minutes,
                                      isDone: log.learnedDay[unit.id] == day))
                used += unit.minutes
                if Double(used) >= budget { break }
            }
        }
        items += reviews

        // 3. Anything else finished today.
        let planned = Set(items.map(\.id))
        var extras: [PlanItem] = []
        for (unitID, learned) in log.learnedDay where learned == day {
            guard let unit = catalog.unit(unitID) else { continue }
            let item = PlanItem(unitID: unitID, track: unit.track, kind: .learn, minutes: unit.minutes, isDone: true)
            if !planned.contains(item.id) { extras.append(item) }
        }
        for (unitID, days) in log.reviewDays where days.contains(day) {
            guard let unit = catalog.unit(unitID) else { continue }
            let item = PlanItem(unitID: unitID, track: unit.track, kind: .review, minutes: unit.reviewMinutes, isDone: true)
            if !planned.contains(item.id) { extras.append(item) }
        }
        extras.sort { $0.id < $1.id }
        return DayPlan(day: day, items: items, extras: extras)
    }

    /// Consecutive days with a completed plan, ending on `day` (or the day before, if `day`
    /// isn't finished yet). Days with nothing left to plan neither count nor break the streak.
    public func streak(on day: Day, log: StudyLog) -> Int {
        guard let first = log.firstDay else { return 0 }
        var count = plan(for: day, log: log).isComplete ? 1 : 0
        var cursor = day.adding(-1, calendar: calendar)
        while cursor >= first {
            let p = plan(for: cursor, log: log)
            if p.items.isEmpty {
                // Nothing left to study that day.
            } else if p.isComplete {
                count += 1
            } else {
                break
            }
            cursor = cursor.adding(-1, calendar: calendar)
        }
        return count
    }

    public func bestStreak(through day: Day, log: StudyLog) -> Int {
        guard let first = log.firstDay, first <= day else { return 0 }
        var best = 0
        var run = 0
        var cursor = first
        while cursor <= day {
            let p = plan(for: cursor, log: log)
            if p.isComplete {
                run += 1
                best = max(best, run)
            } else if !p.items.isEmpty, cursor < day {
                run = 0
            }
            cursor = cursor.adding(1, calendar: calendar)
        }
        return best
    }

    /// One summary per day from `start` through `end`.
    public func history(from start: Day, through end: Day, log: StudyLog) -> [DaySummary] {
        var result: [DaySummary] = []
        var cursor = start
        while cursor <= end {
            let p = plan(for: cursor, log: log)
            result.append(DaySummary(day: cursor, plannedMinutes: p.plannedMinutes, doneMinutes: p.doneMinutes,
                                     goalMet: p.isComplete))
            cursor = cursor.adding(1, calendar: calendar)
        }
        return result
    }

    public func forecast(for track: Track, today: Day, log: StudyLog) -> TrackForecast {
        let units = catalog[track].studyUnits
        let done = units.filter { log.isLearned($0.id) }
        let remaining = units.filter { !log.isLearned($0.id) }.reduce(0) { $0 + $1.minutes }
        var finish: Day?
        if remaining > 0, track.kind.isScheduled, track.language == settings.language {
            func left(_ kind: TrackKind) -> Int {
                catalog[self.track(kind)].studyUnits.filter { !log.isLearned($0.id) }.reduce(0) { $0 + $1.minutes }
            }
            var active = Set(TrackKind.scheduled.filter { left($0) > 0 })
            var waitDays = 0
            // With "introduction first", the other tracks start once it is done.
            if settings.introFirst, track.kind != .intro, active.contains(.intro) {
                let perDay = settings.newMinutes()
                waitDays = perDay > 0 ? Int((Double(left(.intro)) / Double(perDay)).rounded(.up)) : 0
                active.remove(.intro)
            }
            let perDay = settings.budgets(active: active)[track.kind] ?? 0
            if perDay > 0 {
                let days = Int((Double(remaining) / Double(perDay)).rounded(.up))
                // Today counts as a study day if today's plan isn't finished yet.
                finish = today.adding(max(waitDays + days - 1, 0), calendar: calendar)
            }
        }
        return TrackForecast(track: track, doneUnits: done.count, totalUnits: units.count,
                             remainingMinutes: remaining, finishDay: finish)
    }
}
