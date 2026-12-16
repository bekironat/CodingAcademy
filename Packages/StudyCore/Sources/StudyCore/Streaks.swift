import Foundation

/// Where the streak stands on one day.
public struct StreakStatus: Sendable, Hashable, Codable {
    /// Days in a row with enough study, counting this day only once it has enough.
    public var current: Int
    /// The longest run so far, through this day.
    public var best: Int
    /// Streak freezes ready to cover a missed day.
    public var freezes: Int
    /// Whether this day already has enough study to keep the streak.
    public var todayCounts: Bool
    /// Studied days still needed to earn the next freeze (0 when you hold the most you can).
    public var daysToNextFreeze: Int

    public init(current: Int = 0, best: Int = 0, freezes: Int = 0, todayCounts: Bool = false, daysToNextFreeze: Int = StreakRules.freezeEvery) {
        self.current = current
        self.best = best
        self.freezes = freezes
        self.todayCounts = todayCounts
        self.daysToNextFreeze = daysToNextFreeze
    }

    /// The streak ends tonight unless you study: there is one, today doesn't count yet, and no freeze will cover it.
    public var isAtRisk: Bool { current > 0 && !todayCounts && freezes == 0 }

    public static let none = StreakStatus()
}

public enum StreakRules {
    /// Every this many studied days earn a streak freeze...
    public static let freezeEvery = 7
    /// ...up to this many held at once.
    public static let maxFreezes = 2
    /// Practice grades in one day that keep the streak on their own.
    public static let practiceItems = 10
}

/// Every day's streak status from the first study day, computed in one pass.
public struct StreakTimeline: Sendable {
    public var statuses: [Day: StreakStatus] = [:]
    /// Missed days that a freeze covered.
    public var frozenDays: Set<Day> = []

    public func status(on day: Day) -> StreakStatus { statuses[day] ?? .none }
}

extension Planner {
    /// The study that keeps a streak alive: the whole plan, a few minutes of it
    /// (`streakMinimumMinutes`, or the plan itself when that's shorter), or a round of practice.
    public func keepsStreak(_ plan: DayPlan, log: StudyLog) -> Bool {
        if plan.isComplete { return true }
        let planned = plan.plannedMinutes > 0 ? plan.plannedMinutes : Int.max
        let minimum = max(1, min(settings.streakMinimumMinutes, planned))
        if plan.doneMinutes >= minimum { return true }
        return log.gradedCount[plan.day, default: 0] >= StreakRules.practiceItems
    }

    /// Walks from the first study day through `end`. A day with enough study extends the run, and
    /// every `freezeEvery` such days earn a freeze. A missed day uses a freeze if there is one,
    /// otherwise the run ends. Days with nothing planned neither count nor break it.
    /// Each day's status treats that day as "today": not studied yet is not missed yet.
    public func streakTimeline(through end: Day, log: StudyLog) -> StreakTimeline {
        var timeline = StreakTimeline()
        guard let first = log.firstDay, first <= end else { return timeline }
        var run = 0, best = 0, freezes = 0, towardFreeze = 0
        var cursor = first
        while cursor <= end {
            let p = plan(for: cursor, log: log)
            let counts = keepsStreak(p, log: log)
            if counts {
                run += 1
                best = max(best, run)
                if freezes < StreakRules.maxFreezes {
                    towardFreeze += 1
                    if towardFreeze >= StreakRules.freezeEvery {
                        freezes += 1
                        towardFreeze = 0
                    }
                }
            }
            let toNext = freezes >= StreakRules.maxFreezes ? 0 : StreakRules.freezeEvery - towardFreeze
            timeline.statuses[cursor] = StreakStatus(current: run, best: best, freezes: freezes,
                                                     todayCounts: counts, daysToNextFreeze: toNext)
            // Settle the day before moving on, as seen from any later day.
            if !counts, !p.items.isEmpty {
                if run > 0, freezes > 0 {
                    freezes -= 1
                    timeline.frozenDays.insert(cursor)
                } else {
                    run = 0
                    towardFreeze = 0
                }
            }
            cursor = cursor.adding(1, calendar: calendar)
        }
        return timeline
    }

    public func streakStatus(on day: Day, log: StudyLog) -> StreakStatus {
        streakTimeline(through: day, log: log).status(on: day)
    }

    /// Days in a row with enough study, ending on `day` (or the day before, if `day` doesn't count yet).
    public func streak(on day: Day, log: StudyLog) -> Int { streakStatus(on: day, log: log).current }

    public func bestStreak(through day: Day, log: StudyLog) -> Int { streakStatus(on: day, log: log).best }
}
