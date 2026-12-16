import Foundation
import MarkdownCore

/// Which lectures each lecture builds on: the lectures it mentions ("as in Lecture 01", or
/// "Week 01" in courses numbered by week) and the lectures that define the terms it uses.
/// Only earlier lectures count as prerequisites.
public struct ConceptGraph: Sendable {
    public struct Link: Sendable, Hashable {
        public var unitID: String
        /// Higher means more connected: explicit mentions count double, shared terms once each.
        public var weight: Int
        /// Terms from that lecture used here, as card IDs.
        public var terms: [String]
    }

    /// Unit → the lectures it builds on, strongest first.
    public private(set) var prerequisites: [String: [Link]] = [:]
    /// Unit → the lectures that build on it, strongest first.
    public private(set) var dependents: [String: [Link]] = [:]

    public init() {}

    /// - Parameter usedTerms: unit → card IDs of the glossary terms it mentions (from `Glossary.link`).
    public init(content: TrackContent, usedTerms: [String: [String]], maxPerUnit: Int = 6) {
        let lectures = content.catalog.studyUnits
        var weekToUnit: [Int: String] = [:]
        var order: [String: Int] = [:]
        for (index, unit) in lectures.enumerated() {
            order[unit.id] = index
            if let week = Self.week(of: unit) { weekToUnit[week] = unit.id }
        }
        let cardUnit = Dictionary(content.flashcards.map { ($0.id, $0.unitID) }, uniquingKeysWith: { a, _ in a })

        for unit in lectures {
            guard let position = order[unit.id] else { continue }
            var weight: [String: Int] = [:]
            var terms: [String: [String]] = [:]
            let text = content.blocks(of: unit).map(\.plainText).joined(separator: "\n")
            for week in Self.mentionedWeeks(in: text) {
                if let target = weekToUnit[week], let p = order[target], p < position { weight[target, default: 0] += 2 }
            }
            for cardID in usedTerms[unit.id] ?? [] {
                if let target = cardUnit[cardID], let p = order[target], p < position {
                    weight[target, default: 0] += 1
                    terms[target, default: []].append(cardID)
                }
            }
            let links = weight
                .map { Link(unitID: $0.key, weight: $0.value, terms: terms[$0.key] ?? []) }
                .sorted { $0.weight != $1.weight ? $0.weight > $1.weight : (order[$0.unitID] ?? 0) > (order[$1.unitID] ?? 0) }
                .prefix(maxPerUnit)
            prerequisites[unit.id] = Array(links)
            for link in links {
                dependents[link.unitID, default: []].append(Link(unitID: unit.id, weight: link.weight, terms: link.terms))
            }
        }
        for key in dependents.keys { dependents[key]?.sort { $0.weight > $1.weight } }
    }

    /// The number of a "Lecture 07" or "Week 07" unit.
    static func week(of unit: StudyUnit) -> Int? {
        let digits = unit.label.filter(\.isNumber)
        return unit.label.hasPrefix("Week") || unit.label.hasPrefix("Lecture") ? Int(digits) : nil
    }

    /// "Lecture 01", "Week 01", "Lectures 30–34" (both ends and everything between),
    /// "Weeks 41 and 43".
    static func mentionedWeeks(in text: String) -> Set<Int> {
        var weeks: Set<Int> = []
        let pattern = /(?:Weeks?|Lectures?) (\d{1,2})(?:\s*(?:–|-|to|and|,)\s*(\d{1,2}))?/
        for match in text.matches(of: pattern) {
            guard let first = Int(match.1) else { continue }
            weeks.insert(first)
            if let secondText = match.2, let second = Int(secondText) {
                let isRange = !match.0.contains("and") && !match.0.contains(",")
                if isRange, second > first, second - first <= 12 {
                    weeks.formUnion(first...second)
                } else {
                    weeks.insert(second)
                }
            }
        }
        return weeks
    }
}

/// How well a lecture is known, from what you've recorded.
public enum Mastery: Int, Sendable, Comparable, CaseIterable {
    case notStudied, needsWork, learned, solid

    public static func < (a: Mastery, b: Mastery) -> Bool { a.rawValue < b.rawValue }

    public var title: String {
        switch self {
        case .notStudied: "Not studied"
        case .needsWork: "Needs work"
        case .learned: "Learned"
        case .solid: "Solid"
        }
    }
}

extension StudyLog {
    /// Not studied; needs work if its latest grade was Missed or Partly, or most of its graded
    /// exercises and cards were last wrong; solid after two good reviews; learned otherwise.
    public func mastery(of unitID: String) -> Mastery {
        guard isLearned(unitID) else { return .notStudied }
        if let latest = unitGrades[unitID]?.max(by: { $0.key < $1.key }), latest.value < .got {
            return .needsWork
        }
        var graded = 0, wrong = 0
        for source in [RecallSource.exercise, .card, .interview] {
            for item in gradedItems(in: unitID, source: source) {
                guard let last = lastGrade(ofItem: item) else { continue }
                graded += 1
                if last.grade == .missed { wrong += 1 }
            }
        }
        if graded >= 2, wrong * 2 >= graded { return .needsWork }
        let goodDays = (reviewDays[unitID]?.count ?? 0) + (unitGrades[unitID]?.values.filter { $0 == .got }.count ?? 0)
        return goodDays >= 2 ? .solid : .learned
    }
}
