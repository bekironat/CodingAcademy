import Foundation

// MARK: - Goals

/// Why you're taking a course. The goal picks the subjects to suggest, which tracks the path
/// uses, and which areas count (see `PlacementArea.focus`).
public enum CourseGoal: String, Codable, Sendable, CaseIterable, Identifiable {
    case interview
    case refresh
    case switchLanguage
    case systems
    case backend
    case fundamentals
    case fillGaps

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .interview: "Prepare for an interview"
        case .refresh: "Refresh what I used to know"
        case .switchLanguage: "Switch to a new language"
        case .systems: "Grow into systems programming"
        case .backend: "Add backend skills"
        case .fundamentals: "Learn programming fundamentals"
        case .fillGaps: "Fill gaps in what I know"
        }
    }

    public var subtitle: String {
        switch self {
        case .interview: "Interview questions first, lessons only where the quiz finds gaps."
        case .refresh: "Quick reviews of what you know, lessons for what's faded."
        case .switchLanguage: "Skip the ideas you already know from your current language."
        case .systems: "Memory, concurrency and how computers run your code."
        case .backend: "Concurrency, networking, data and service design."
        case .fundamentals: "Data structures, algorithms and a first language."
        case .fillGaps: "Let the quiz decide what's missing."
        }
    }

    public var systemImage: String {
        switch self {
        case .interview: "person.2.wave.2"
        case .refresh: "arrow.clockwise"
        case .switchLanguage: "arrow.left.arrow.right"
        case .systems: "cpu"
        case .backend: "server.rack"
        case .fundamentals: "square.stack.3d.up"
        case .fillGaps: "puzzlepiece"
        }
    }

    /// The tag `placement.md` uses for areas this goal focuses on. Nil: every area counts.
    public var focusTag: String? {
        switch self {
        case .interview: "interview"
        case .systems: "systems"
        case .backend: "backend"
        default: nil
        }
    }

    /// The tracks the path is built from, in the order they're studied within a subject.
    public var tracks: [TrackKind] {
        switch self {
        case .interview, .refresh: [.intro, .interview]
        case .switchLanguage, .systems, .backend, .fundamentals, .fillGaps: [.intro, .deepDive]
        }
    }

    /// The tag in `languages.json` (`goals`) that suggests a subject for this goal.
    public var manifestTag: String {
        switch self {
        case .switchLanguage: "switch"
        default: rawValue
        }
    }

    /// Subjects to suggest: those the manifest tags with this goal, plus, for goals about what
    /// you know already, the subjects you said you know.
    public func suggestedSubjects(known: Set<String>, manifest: ContentManifest) -> [String] {
        let tagged = manifest.languages.filter { $0.goals.contains(manifestTag) }.map(\.id)
        let knownSubjects = manifest.languages.map(\.id).filter { known.contains($0) }
        let picked: [String] = switch self {
        case .refresh, .fillGaps: knownSubjects
        case .interview: Array(knownSubjects.prefix(1)) + tagged
        case .switchLanguage: tagged.filter { !known.contains($0) }.prefix(1).map { $0 }
        case .systems, .backend, .fundamentals: tagged
        }
        var seen: Set<String> = []
        return picked.filter { seen.insert($0).inserted }
    }
}

/// How long you've been programming.
public enum Experience: String, Codable, Sendable, CaseIterable, Identifiable {
    case none
    case underOne
    case oneToThree
    case threeToSeven
    case moreThanSeven

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .none: "I'm new to programming"
        case .underOne: "Under a year"
        case .oneToThree: "1 to 3 years"
        case .threeToSeven: "3 to 7 years"
        case .moreThanSeven: "More than 7 years"
        }
    }
}

/// The questionnaire's answers.
public struct CourseRequest: Codable, Sendable, Hashable {
    public var goal: CourseGoal
    /// Subject IDs from the manifest you already know, plus free names of other languages.
    public var known: Set<String>
    public var experience: Experience
    public var subjects: [String]
    public var dailyMinutes: Int
    public var targetDay: Day?

    public init(goal: CourseGoal = .fillGaps, known: Set<String> = [], experience: Experience = .oneToThree,
                subjects: [String] = [], dailyMinutes: Int = 30, targetDay: Day? = nil) {
        self.goal = goal
        self.known = known
        self.experience = experience
        self.subjects = subjects
        self.dailyMinutes = dailyMinutes
        self.targetDay = targetDay
    }

    /// The level each area's first question is asked at. Knowing the subject starts higher;
    /// programming experience in general raises the introduction's start.
    public func startLevels(for areas: [PlacementArea]) -> [String: PlacementLevel] {
        let programs = experience != .none && experience != .underOne
        let senior = experience == .threeToSeven || experience == .moreThanSeven
        return Dictionary(uniqueKeysWithValues: areas.map { area in
            let knows = known.contains(area.subject)
            let level: PlacementLevel = switch area.kind {
            case .intro: knows ? (senior ? .advanced : .working) : (programs ? .working : .basic)
            default: knows ? .working : .basic
            }
            return (area.id, level)
        })
    }

    /// The areas the quiz covers and the path draws from, in study order, subject by subject.
    public func areas(banks: [String: PlacementBank]) -> [PlacementArea] {
        subjects.flatMap { subject -> [PlacementArea] in
            guard let bank = banks[subject] else { return [] }
            return Self.areas(of: bank, goal: goal)
        }
    }

    static func areas(of bank: PlacementBank, goal: CourseGoal) -> [PlacementArea] {
        let inTracks = bank.areas.filter { goal.tracks.contains($0.kind) }
        if let focus = goal.focusTag, inTracks.contains(where: { $0.focus.contains(focus) }) {
            return inTracks.filter { $0.focus.contains(focus) || $0.focus.contains("core") }
        }
        return inTracks
    }
}

// MARK: - Course

/// A course: a goal, the quiz results and the fixed path built from them. Synced through iCloud.
public struct Course: Codable, Sendable, Hashable, Identifiable {
    public var id: String
    public var title: String
    public var request: CourseRequest
    public var outcomes: [AreaOutcome]
    public var answers: [PlacementAnswer]
    /// Units to study, in order.
    public var path: [String]
    /// Units you already know: quick reviews that never count toward a day's goal.
    public var optional: [String]
    public var startDay: Day
    public var isPaused: Bool

    public init(id: String = UUID().uuidString, title: String, request: CourseRequest, outcomes: [AreaOutcome],
                answers: [PlacementAnswer], path: [String], optional: [String], startDay: Day, isPaused: Bool = false) {
        self.id = id
        self.title = title
        self.request = request
        self.outcomes = outcomes
        self.answers = answers
        self.path = path
        self.optional = optional
        self.startDay = startDay
        self.isPaused = isPaused
    }

    public var dailyMinutes: Int { request.dailyMinutes }

    public func outcome(for areaID: String) -> AreaOutcome? { outcomes.first { $0.areaID == areaID } }
}

/// Turns quiz results into a fixed path.
public enum CourseBuilder {
    /// The required and optional units of one area for its result.
    ///
    /// New: every unit is required. Shaky: the harder half is required and the first half is
    /// optional. Solid: everything is optional. Units a right answer credited are optional in any case.
    public static func split(_ area: PlacementArea, outcome: AreaOutcome?) -> (required: [String], optional: [String]) {
        let result = outcome?.result ?? .new
        let credited = Set(outcome?.creditedUnits ?? [])
        var required: [String] = []
        var optional: [String] = []
        let half = area.unitIDs.count / 2
        for (index, unit) in area.unitIDs.enumerated() {
            let known = switch result {
            case .new: false
            case .shaky: index < half
            case .solid: true
            }
            if known || credited.contains(unit) { optional.append(unit) } else { required.append(unit) }
        }
        return (required, optional)
    }

    /// Builds the course. Within a subject, units keep their book order: the introduction, then
    /// the deep dive or the interview guide. Subjects are interleaved so each gets about the same
    /// study time, which keeps a two-subject course moving on both.
    public static func build(request: CourseRequest, banks: [String: PlacementBank], outcomes: [String: AreaOutcome],
                             answers: [PlacementAnswer], catalog: Catalog, title: String? = nil, startDay: Day = .today(),
                             id: String = UUID().uuidString) -> Course {
        var queues: [[String]] = []
        var optional: [String] = []
        for subject in request.subjects {
            guard let bank = banks[subject] else { continue }
            let areas = CourseRequest.areas(of: bank, goal: request.goal)
            var queue: [String] = []
            for kind in request.goal.tracks {
                if kind == .interview {
                    queue += catalog[Track(language: subject, kind: .interview)].studyUnits.map(\.id)
                    continue
                }
                for area in areas where area.kind == kind {
                    let (required, known) = split(area, outcome: outcomes[area.id])
                    queue += required
                    optional += known
                }
            }
            if !queue.isEmpty { queues.append(queue) }
        }
        // Interleave: always take the next unit from the subject with the least time so far.
        var path: [String] = []
        var spent = Array(repeating: 0, count: queues.count)
        var positions = Array(repeating: 0, count: queues.count)
        while true {
            let open = queues.indices.filter { positions[$0] < queues[$0].count }
            guard let next = open.min(by: { spent[$0] != spent[$1] ? spent[$0] < spent[$1] : $0 < $1 }) else { break }
            let unit = queues[next][positions[next]]
            positions[next] += 1
            spent[next] += catalog.unit(unit)?.minutes ?? 10
            path.append(unit)
        }
        let areaIDs = Set(request.areas(banks: banks).map(\.id))
        let kept = outcomes.values.filter { areaIDs.contains($0.areaID) }.sorted { $0.areaID < $1.areaID }
        return Course(id: id, title: title ?? defaultTitle(request: request, banks: banks), request: request,
                      outcomes: kept, answers: answers, path: path, optional: optional, startDay: startDay)
    }

    static func defaultTitle(request: CourseRequest, banks: [String: PlacementBank]) -> String {
        request.goal.title
    }
}

// MARK: - Scheduling

/// Where a course stands.
public struct CourseForecast: Sendable, Hashable {
    public var doneUnits: Int
    public var totalUnits: Int
    public var remainingMinutes: Int
    /// Nil when the course is finished.
    public var finishDay: Day?
    /// Days past the target date the course is expected to finish. Negative: ahead of it.
    /// Nil without a target or when finished.
    public var daysBehind: Int?

    public var fraction: Double { totalUnits == 0 ? 0 : Double(doneUnits) / Double(totalUnits) }
    public var isFinished: Bool { totalUnits > 0 && doneUnits == totalUnits }
}

/// Plans each day of a course. Courses run beside the daily plan and each other; all of them
/// read the same study log, so a unit studied anywhere is done everywhere.
public struct CourseScheduler: Sendable {
    public var catalog: Catalog
    public var calendar: Calendar

    public init(catalog: Catalog, calendar: Calendar = .current) {
        self.catalog = catalog
        self.calendar = calendar
    }

    /// Minutes of a course's day set aside for spaced reviews of its units.
    public static func reviewAllowance(dailyMinutes: Int) -> Int {
        dailyMinutes >= 20 ? max(5, dailyMinutes / 5) : 0
    }

    /// One day of a course: due reviews of units on its path, then the next units of the path,
    /// as close to the daily minutes as whole units allow (always at least one). Like the daily
    /// plan, it depends only on what was recorded before `day`.
    public func plan(for course: Course, day: Day, log: StudyLog) -> DayPlan {
        guard !course.isPaused else { return DayPlan(day: day, items: [], extras: []) }
        var reviews: [PlanItem] = []
        let allowance = Self.reviewAllowance(dailyMinutes: course.dailyMinutes)
        if allowance > 0 {
            var due: [(overdue: Int, order: Int, unit: StudyUnit)] = []
            for (order, id) in course.path.enumerated() {
                guard let unit = catalog.unit(id), let state = log.reviewState(of: unit, before: day),
                      let dueDay = state.dueDay(intervals: Planner.reviewIntervals, calendar: calendar),
                      dueDay <= day else { continue }
                due.append((dueDay.days(until: day, calendar: calendar), order, unit))
            }
            due.sort { $0.overdue != $1.overdue ? $0.overdue > $1.overdue : $0.order < $1.order }
            var used = 0
            for candidate in due {
                guard used + candidate.unit.reviewMinutes <= allowance else { continue }
                reviews.append(PlanItem(unitID: candidate.unit.id, track: candidate.unit.track, kind: .review,
                                        minutes: candidate.unit.reviewMinutes, isDone: log.didReview(candidate.unit.id, on: day)))
                used += candidate.unit.reviewMinutes
            }
        }
        let budget = Double(max(1, course.dailyMinutes - reviews.reduce(0) { $0 + $1.minutes }))
        var items: [PlanItem] = []
        var used = 0
        for id in course.path {
            guard let unit = catalog.unit(id), !log.isLearned(id, before: day) else { continue }
            guard used == 0 || abs(Double(used + unit.minutes) - budget) < abs(Double(used) - budget) else { break }
            items.append(PlanItem(unitID: id, track: unit.track, kind: .learn, minutes: unit.minutes,
                                  isDone: log.learnedDay[id] == day))
            used += unit.minutes
            if Double(used) >= budget { break }
        }
        return DayPlan(day: day, items: items + reviews, extras: [])
    }

    /// Progress, the expected finish day at the course's daily minutes, and how that compares
    /// with the target date.
    public func forecast(for course: Course, today: Day, log: StudyLog) -> CourseForecast {
        let units = course.path.compactMap { catalog.unit($0) }
        let done = units.filter { log.isLearned($0.id) }.count
        let remaining = units.filter { !log.isLearned($0.id) }.reduce(0) { $0 + $1.minutes }
        var finish: Day?
        var behind: Int?
        if remaining > 0 {
            let perDay = max(1, course.dailyMinutes - Self.reviewAllowance(dailyMinutes: course.dailyMinutes) / 2)
            let days = Int((Double(remaining) / Double(perDay)).rounded(.up))
            let studiedToday = units.contains { log.learnedDay[$0.id] == today }
            let start = studiedToday ? today.adding(1, calendar: calendar) : today
            finish = start.adding(max(0, days - 1), calendar: calendar)
            if let target = course.request.targetDay, let finish {
                behind = target.days(until: finish, calendar: calendar)
            }
        }
        return CourseForecast(doneUnits: done, totalUnits: units.count, remainingMinutes: remaining,
                              finishDay: finish, daysBehind: behind)
    }

    /// Units shared with other courses: studying them once counts for all.
    public static func overlap(_ course: Course, with others: [Course]) -> Set<String> {
        let mine = Set(course.path)
        return Set(others.filter { $0.id != course.id }.flatMap(\.path)).intersection(mine)
    }

    /// Latest result per area across courses, for reuse within `days` of `today`.
    public static func recentOutcomes(_ courses: [Course], today: Day, within days: Int = 30,
                                      calendar: Calendar = .current) -> [String: AreaOutcome] {
        var result: [String: AreaOutcome] = [:]
        for outcome in courses.flatMap(\.outcomes) where !outcome.inferred {
            guard outcome.day.days(until: today, calendar: calendar) <= days else { continue }
            if let existing = result[outcome.areaID], existing.day >= outcome.day { continue }
            result[outcome.areaID] = outcome
        }
        return result
    }
}
