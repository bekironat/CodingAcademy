import Foundation
import MarkdownCore

// MARK: - Bank

/// How hard a placement question is.
public enum PlacementLevel: Int, Codable, Sendable, Comparable, CaseIterable {
    /// Can read and use the basics.
    case basic = 1
    /// Uses it day to day without looking things up.
    case working = 2
    /// Knows the edge cases and why it works the way it does.
    case advanced = 3

    public static func < (a: PlacementLevel, b: PlacementLevel) -> Bool { a.rawValue < b.rawValue }

    public var title: String {
        switch self {
        case .basic: "Basic"
        case .working: "Working"
        case .advanced: "Advanced"
        }
    }

    var harder: PlacementLevel? { PlacementLevel(rawValue: rawValue + 1) }
    var easier: PlacementLevel? { PlacementLevel(rawValue: rawValue - 1) }
}

/// One skill area a placement quiz measures: a part of the introduction or a phase of the deep dive.
/// Every study unit belongs to exactly one area, so a result maps straight onto lessons.
public struct PlacementArea: Sendable, Hashable, Identifiable {
    /// The group's ID: `rust/intro/part-ii-ownership`.
    public var id: String
    public var subject: String
    public var kind: TrackKind
    /// "Part II", "Phase III".
    public var label: String
    public var title: String
    /// Goal tags from the bank's Areas list (`systems`, `backend`, `interview`, `core`).
    public var focus: Set<String>
    /// The area's study units in study order.
    public var unitIDs: [String]

    public var displayTitle: String { [label, title].filter { !$0.isEmpty }.joined(separator: " · ") }
}

/// A placement question: multiple choice (checked by the app) or a short answer (graded by you
/// against the model answer).
public struct PlacementQuestion: Sendable, Identifiable, Equatable {
    public enum Kind: String, Sendable {
        case choice
        case shortAnswer
    }

    /// `rust/placement/own-2a`.
    public var id: String
    public var subject: String
    public var areaID: String
    public var level: PlacementLevel
    /// Units the question checks. Answering it right lets the path skip them.
    public var unitIDs: [String]
    public var title: String
    /// Code and text shown before the options.
    public var stem: [MarkdownBlock]
    /// Empty for a short answer.
    public var options: [[MarkdownBlock]]
    public var correctIndex: Int?
    /// Why the answer is right (multiple choice), or the model answer (short answer).
    public var explanation: [MarkdownBlock]

    public var kind: Kind { options.isEmpty ? .shortAnswer : .choice }
}

/// One subject's placement questions, read from `Content/<subject>/placement.md`:
///
/// ```markdown
/// # Rust Placement Quiz
///
/// ## Areas                         ← optional goal tags per area
/// - intro Part II: systems, core
/// - deepDive Phase III: systems, backend
///
/// ## Questions
///
/// ### own-2a                       ← question ID, unique in the file
/// Level 2 · intro/lesson-05, intro/lesson-06
///
/// What does this print?
/// ```rust
/// …
/// ```
/// - [ ] hi
/// - [x] It doesn't compile         ← the correct option is checked
///
/// Explanation…
///
/// ### own-3b
/// Level 3 · intro/lesson-06
///
/// Why can't you hold two `&mut` to one value?
///
/// **Model answer**                 ← no options: a short answer, graded by you
///
/// The answer…
/// ```
///
/// A question's area is the area of its first unit. Areas without tags count for every goal.
public struct PlacementBank: Sendable {
    public var subject: String
    /// Every area of the subject's introduction and deep dive, in study order.
    public var areas: [PlacementArea]
    public var questions: [PlacementQuestion]

    public init(subject: String, areas: [PlacementArea], questions: [PlacementQuestion]) {
        self.subject = subject
        self.areas = areas
        self.questions = questions
    }

    public func area(_ id: String) -> PlacementArea? { areas.first { $0.id == id } }

    public func questions(in areaID: String, level: PlacementLevel) -> [PlacementQuestion] {
        questions.filter { $0.areaID == areaID && $0.level == level }
    }

    public func hasQuestions(in areaID: String) -> Bool { questions.contains { $0.areaID == areaID } }

    /// The areas a placement quiz can measure for a subject: the introduction's parts and the deep
    /// dive's phases, without orientation and reference groups.
    public static func areas(subject: String, catalog: Catalog) -> [PlacementArea] {
        [TrackKind.intro, .deepDive].flatMap { kind -> [PlacementArea] in
            let track = catalog[Track(language: subject, kind: kind)]
            return track.groups.compactMap { group in
                let units = group.unitIDs.compactMap { catalog.unit($0) }.filter { !$0.isReference }
                guard !units.isEmpty, !group.label.isEmpty else { return nil }
                return PlacementArea(id: group.id, subject: subject, kind: kind, label: group.label,
                                     title: group.title, focus: [], unitIDs: units.map(\.id))
            }
        }
    }

    /// Parses `source` against the catalog. Problems (unknown units or areas, bad meta lines,
    /// wrong option counts, duplicate IDs) are returned so tests can catch them.
    public static func parse(_ source: String, subject: String, catalog: Catalog) -> (bank: PlacementBank, problems: [String]) {
        var areas = Self.areas(subject: subject, catalog: catalog)
        let document = MarkdownParser.parse(source)
        var problems: [String] = []
        var questions: [PlacementQuestion] = []
        var section = ""
        var name: String?
        var blocks: [MarkdownBlock] = []

        func resolveUnit(_ text: String) -> String? {
            let trimmed = text.trimmingCharacters(in: .whitespaces)
            let id = trimmed.hasPrefix(subject + "/") ? trimmed : "\(subject)/\(trimmed)"
            return catalog.unit(id).map(\.id)
        }

        func flush() {
            defer { name = nil; blocks = [] }
            guard let name else { return }
            let where_ = "\(subject) › \(name)"
            guard case .paragraph(let meta)? = blocks.first,
                  let match = meta.plainText.firstMatch(of: /^\s*Level\s+([123])\s*·\s*(.+)$/),
                  let levelNumber = Int(match.1), let level = PlacementLevel(rawValue: levelNumber) else {
                problems.append("\(where_): first line must be `Level N · unit, unit`"); return
            }
            var units: [String] = []
            for part in match.2.split(separator: ",") {
                if let unit = resolveUnit(String(part)) { units.append(unit) } else {
                    problems.append("\(where_): unknown unit \(part.trimmingCharacters(in: .whitespaces))")
                }
            }
            guard let first = units.first, let area = areas.first(where: { $0.unitIDs.contains(first) }) else {
                problems.append("\(where_): its first unit isn't in an introduction part or deep-dive phase"); return
            }
            let body = Array(blocks.dropFirst())
            var stem = body
            var options: [[MarkdownBlock]] = []
            var correct: Int?
            var explanation: [MarkdownBlock] = []
            if let listIndex = body.firstIndex(where: {
                if case .list(let list) = $0 { return list.items.contains { $0.checkbox != nil } }
                return false
            }), case .list(let list) = body[listIndex] {
                let checked = list.items.indices.filter { list.items[$0].checkbox == true }
                guard checked.count == 1, list.items.count >= 3 else {
                    problems.append("\(where_): needs one correct option of at least three"); return
                }
                stem = Array(body[..<listIndex])
                options = list.items.map(\.blocks)
                correct = checked[0]
                explanation = Array(body[(listIndex + 1)...])
            } else if let marker = body.firstIndex(where: {
                if case .paragraph(let inlines) = $0 {
                    return inlines.plainText.trimmingCharacters(in: .whitespaces).lowercased() == "model answer"
                }
                return false
            }) {
                stem = Array(body[..<marker])
                explanation = Array(body[(marker + 1)...])
                if explanation.isEmpty { problems.append("\(where_): empty model answer"); return }
            } else {
                problems.append("\(where_): needs options or a **Model answer**"); return
            }
            if stem.isEmpty { problems.append("\(where_): no question text"); return }
            let id = "\(subject)/placement/\(name)"
            if questions.contains(where: { $0.id == id }) { problems.append("\(where_): duplicate ID"); return }
            let title = stem.first.map { block -> String in
                if case .paragraph(let inlines) = block { return inlines.plainText }
                return "Question"
            } ?? "Question"
            questions.append(PlacementQuestion(id: id, subject: subject, areaID: area.id, level: level, unitIDs: units,
                                               title: title, stem: stem, options: options, correctIndex: correct,
                                               explanation: explanation))
        }

        for block in document.blocks {
            switch block {
            case .heading(let level, let inlines, _) where level <= 2:
                flush()
                section = inlines.plainText.trimmingCharacters(in: .whitespaces).lowercased()
            case .heading(3, let inlines, _):
                flush()
                name = inlines.plainText.trimmingCharacters(in: .whitespaces)
            case .list(let list) where section == "areas" && name == nil:
                for item in list.items {
                    let text = item.blocks.map(\.plainText).joined(separator: " ")
                    guard let match = text.firstMatch(of: /^\s*(intro|deepDive)\s+([^:]+):\s*(.+)$/),
                          let kind = TrackKind(rawValue: String(match.1)) else {
                        problems.append("\(subject) › Areas: can't read “\(text)”"); continue
                    }
                    let label = match.2.trimmingCharacters(in: .whitespaces)
                    let tags = match.3.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
                    guard let index = areas.firstIndex(where: { $0.kind == kind && $0.label == label }) else {
                        problems.append("\(subject) › Areas: no \(kind.rawValue) group labelled \(label)"); continue
                    }
                    areas[index].focus.formUnion(tags.filter { !$0.isEmpty })
                }
            default:
                if name != nil { blocks.append(block) }
            }
        }
        flush()
        return (PlacementBank(subject: subject, areas: areas, questions: questions), problems)
    }
}

// MARK: - Results

/// What the quiz found for one area.
public enum AreaResult: String, Codable, Sendable, Hashable, CaseIterable {
    /// Not known yet: every lesson is required.
    case new
    /// Partly known: the harder half is required, the rest becomes optional review.
    case shaky
    /// Known: every lesson becomes optional review.
    case solid

    public var title: String {
        switch self {
        case .new: "New"
        case .shaky: "Shaky"
        case .solid: "Solid"
        }
    }
}

/// How a placement question was answered. "I don't know" is `wrong`.
public enum PlacementGrade: String, Codable, Sendable, Hashable {
    case right
    case partly
    case wrong
}

public struct PlacementAnswer: Codable, Sendable, Hashable {
    public var questionID: String
    public var areaID: String
    public var level: PlacementLevel
    public var grade: PlacementGrade

    public init(questionID: String, areaID: String, level: PlacementLevel, grade: PlacementGrade) {
        self.questionID = questionID
        self.areaID = areaID
        self.level = level
        self.grade = grade
    }
}

/// One area's result and the units it credited.
public struct AreaOutcome: Codable, Sendable, Hashable {
    public var areaID: String
    public var result: AreaResult
    /// Units of questions answered right: the path treats them as known.
    public var creditedUnits: [String]
    /// True when the result wasn't measured: the subject was skipped as new, the area has no
    /// questions, or earlier areas showed it's all new.
    public var inferred: Bool
    public var day: Day

    public init(areaID: String, result: AreaResult, creditedUnits: [String] = [], inferred: Bool = false, day: Day) {
        self.areaID = areaID
        self.result = result
        self.creditedUnits = creditedUnits
        self.inferred = inferred
        self.day = day
    }
}

// MARK: - Quiz

/// A short adaptive placement quiz over a set of areas.
///
/// Each area gets one question at its starting level, and a follow-up when the budget allows:
/// right at Working moves up to Advanced, wrong moves down to Basic. Advanced passed is Solid,
/// Basic missed is New, anything between is Shaky. After two areas in a row come out New in one
/// subject's track, the rest of that track is taken as new without asking.
public struct PlacementQuiz: Sendable {
    public struct Step: Sendable, Hashable {
        public var areaID: String
        public var level: PlacementLevel
        public var isFollowUp: Bool
    }

    private enum State: Sendable {
        case pending
        case asked(first: PlacementLevel, level: PlacementLevel, count: Int, credited: [String])
        case done(AreaOutcome)
    }

    public private(set) var areas: [PlacementArea]
    public private(set) var answers: [PlacementAnswer] = []
    public private(set) var current: PlacementQuestion?
    public let maxQuestions: Int
    private let banks: [String: PlacementBank]
    private let startLevels: [String: PlacementLevel]
    private var states: [String: State] = [:]
    private var used: Set<String>
    private var rng: SeededGenerator
    private let day: Day

    /// - Parameters:
    ///   - areas: the areas in scope, in the order to ask them.
    ///   - startLevels: area ID → the level its first question is asked at.
    ///   - known: recent results to reuse; those areas aren't asked again.
    ///   - avoid: question IDs to skip when another question at the same level exists (a retake).
    public init(banks: [PlacementBank], areas: [PlacementArea], startLevels: [String: PlacementLevel],
                known: [String: AreaOutcome] = [:], maxQuestions: Int? = nil, avoid: Set<String> = [],
                seed: UInt64 = 1, day: Day = .today()) {
        let bySubject = Dictionary(uniqueKeysWithValues: banks.map { ($0.subject, $0) })
        self.banks = bySubject
        self.areas = areas
        self.startLevels = startLevels
        self.used = avoid
        self.rng = SeededGenerator(seed: seed)
        self.day = day
        let asked = areas.filter { known[$0.id] == nil && (bySubject[$0.subject]?.hasQuestions(in: $0.id) ?? false) }
        self.maxQuestions = maxQuestions ?? Self.defaultLength(areas: asked.count)
        for area in areas {
            if let outcome = known[area.id] {
                states[area.id] = .done(outcome)
            } else if !(bySubject[area.subject]?.hasQuestions(in: area.id) ?? false) {
                states[area.id] = .done(AreaOutcome(areaID: area.id, result: .new, inferred: true, day: day))
            } else {
                states[area.id] = .pending
            }
        }
        advance()
    }

    /// One question per area plus up to half as many follow-ups, between 8 and 24 in all.
    public static func defaultLength(areas: Int) -> Int {
        guard areas > 0 else { return 0 }
        return min(24, max(min(8, areas * 2), areas + areas / 2))
    }

    public var isFinished: Bool { current == nil }
    public var askedCount: Int { answers.count }

    /// Questions still to come if every remaining area takes one question (a lower bound).
    public var remainingEstimate: Int {
        let pending = areas.filter { isPending($0.id) }.count
        return max(0, min(maxQuestions - answers.count, pending + (current == nil ? 0 : 1)))
    }

    private func isPending(_ areaID: String) -> Bool {
        if case .pending = states[areaID] { return true }
        return false
    }

    /// Every area's outcome. Areas never reached (the budget ran out) count as new.
    public var outcomes: [String: AreaOutcome] {
        var result: [String: AreaOutcome] = [:]
        for area in areas {
            switch states[area.id] {
            case .done(let outcome)?: result[area.id] = outcome
            case .asked(_, _, _, let credited)?:
                result[area.id] = AreaOutcome(areaID: area.id, result: credited.isEmpty ? .new : .shaky,
                                              creditedUnits: credited, day: day)
            default: result[area.id] = AreaOutcome(areaID: area.id, result: .new, inferred: true, day: day)
            }
        }
        return result
    }

    /// Records the answer to `current` and moves to the next question.
    public mutating func answer(_ grade: PlacementGrade) {
        guard let question = current else { return }
        answers.append(PlacementAnswer(questionID: question.id, areaID: question.areaID, level: question.level, grade: grade))
        guard case .asked(let first, let level, let count, var credited)? = states[question.areaID] else { return }
        if grade == .right { credited += question.unitIDs.filter { !credited.contains($0) } }
        func finish(_ result: AreaResult) {
            states[question.areaID] = .done(AreaOutcome(areaID: question.areaID, result: result, creditedUnits: credited, day: day))
        }
        let canFollowUp = count < 2 && followUpBudget > 0
        if count == 1 {
            switch grade {
            case .right:
                if level == .advanced { finish(.solid) }
                else if level == .working, canFollowUp,
                        ask(question.areaID, at: .advanced, first: first, count: 2, credited: credited) {}
                else { finish(.shaky) }
            case .partly:
                finish(.shaky)
            case .wrong:
                if let easier = level.easier, canFollowUp,
                   ask(question.areaID, at: easier, first: first, count: 2, credited: credited) {}
                else { finish(.new) }
            }
        } else if level > first {
            // Went up a level: passing it shows the area is known.
            finish(grade == .right ? .solid : .shaky)
        } else {
            // Went down a level: the basics decide between shaky and new.
            finish(grade == .wrong ? .new : .shaky)
        }
        if case .done(let outcome)? = states[question.areaID] {
            if outcome.result == .new { inferRestIfNew(after: question.areaID) }
            advance()
        }
    }

    /// "I'm new to this": every area of the subject not answered yet is new.
    public mutating func skipSubject(_ subject: String) {
        for area in areas where area.subject == subject {
            switch states[area.id] {
            case .pending?, .asked?:
                states[area.id] = .done(AreaOutcome(areaID: area.id, result: .new, inferred: true, day: day))
            default: break
            }
        }
        advance()
    }

    /// Follow-ups still allowed once every pending area has had its first question.
    private var followUpBudget: Int {
        let pending = areas.filter { isPending($0.id) }.count
        return maxQuestions - answers.count - pending
    }

    /// Two measured New areas in a row in one subject's track: the rest of that track is new too.
    private mutating func inferRestIfNew(after areaID: String) {
        guard let area = areas.first(where: { $0.id == areaID }) else { return }
        let siblings = areas.filter { $0.subject == area.subject && $0.kind == area.kind }
        guard let index = siblings.firstIndex(where: { $0.id == areaID }), index > 0 else { return }
        guard case .done(let previous)? = states[siblings[index - 1].id], previous.result == .new, !previous.inferred else { return }
        for later in siblings[(index + 1)...] where isPending(later.id) {
            states[later.id] = .done(AreaOutcome(areaID: later.id, result: .new, inferred: true, day: day))
        }
    }

    @discardableResult
    private mutating func ask(_ areaID: String, at level: PlacementLevel, first: PlacementLevel, count: Int, credited: [String]) -> Bool {
        guard let area = areas.first(where: { $0.id == areaID }), let bank = banks[area.subject] else { return false }
        // The nearest level that has a question, preferring the one asked for.
        let order = [level] + PlacementLevel.allCases.filter { $0 != level }.sorted { abs($0.rawValue - level.rawValue) < abs($1.rawValue - level.rawValue) }
        for candidate in order {
            // A follow-up must actually move in the intended direction.
            if count > 1, (level > first && candidate <= first) || (level < first && candidate >= first) { continue }
            let pool = bank.questions(in: areaID, level: candidate)
            guard !pool.isEmpty else { continue }
            let fresh = pool.filter { !used.contains($0.id) }
            let choice = (fresh.isEmpty ? pool : fresh).randomElement(using: &rng)!
            used.insert(choice.id)
            states[areaID] = .asked(first: count == 1 ? candidate : first, level: candidate, count: count, credited: credited)
            current = choice
            return true
        }
        return false
    }

    private mutating func advance() {
        current = nil
        guard answers.count < maxQuestions else {
            return
        }
        for area in areas where isPending(area.id) {
            let start = startLevels[area.id] ?? .working
            if ask(area.id, at: start, first: start, count: 1, credited: []) { return }
            states[area.id] = .done(AreaOutcome(areaID: area.id, result: .new, inferred: true, day: day))
        }
    }
}

/// A small deterministic random generator (SplitMix64), so a quiz can be replayed in tests.
public struct SeededGenerator: RandomNumberGenerator, Sendable {
    private var state: UInt64

    public init(seed: UInt64) { state = seed }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
