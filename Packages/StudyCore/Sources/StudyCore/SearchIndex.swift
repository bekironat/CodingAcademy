import Foundation
import MarkdownCore

/// Full-text search over the study material: sections and their text, Key definitions,
/// interview questions and exercises.
public struct SearchIndex: Sendable {
    public enum Kind: String, Sendable, CaseIterable {
        case section, definition, question, exercise

        public var title: String {
            switch self {
            case .section: "Sections"
            case .definition: "Definitions"
            case .question: "Interview Questions"
            case .exercise: "Exercises"
            }
        }
    }

    public struct Result: Sendable, Identifiable, Hashable {
        public var id: String
        public var kind: Kind
        public var unitID: String
        public var title: String
        /// A short excerpt around the first match, or the start of the text.
        public var snippet: String
        /// The top-level block to scroll to in the unit, for matches in a section's text.
        public var blockIndex: Int?
        /// The card, question or exercise ID, for those kinds.
        public var itemID: String?
        var score: Int
    }

    struct Entry: Sendable {
        var id: String
        var kind: Kind
        var unitID: String
        var title: String
        var folded: String          // lowercased title + text
        var text: String
        var blockIndex: Int?
        var itemID: String?
        var titleLength: Int
    }

    private var entries: [Entry] = []

    public init() {}

    public init(contents: [TrackContent]) {
        for content in contents {
            for unit in content.catalog.units {
                let title = unit.displayTitle
                entries.append(Entry(id: unit.id, kind: .section, unitID: unit.id, title: title,
                                     folded: Self.fold(title), text: "", blockIndex: nil, itemID: nil,
                                     titleLength: title.count))
                for (index, block) in zip(unit.blocks, content.blocks(of: unit)) {
                    if case .codeBlock = block { continue }
                    let text = block.plainText
                    guard text.count > 2 else { continue }
                    entries.append(Entry(id: "\(unit.id)@\(index)", kind: .section, unitID: unit.id, title: title,
                                         folded: Self.fold(text), text: text, blockIndex: index, itemID: nil,
                                         titleLength: title.count))
                }
            }
            for card in content.flashcards {
                let text = card.definition.map(\.plainText).joined(separator: " ")
                entries.append(Entry(id: card.id, kind: .definition, unitID: card.unitID, title: card.termText,
                                     folded: Self.fold(card.termText + "\n" + text), text: text, blockIndex: nil,
                                     itemID: card.id, titleLength: card.termText.count))
            }
            for question in content.interviewQuestions {
                let text = question.answer.map(\.plainText).joined(separator: " ")
                entries.append(Entry(id: question.id, kind: .question, unitID: question.unitID, title: question.promptText,
                                     folded: Self.fold(question.promptText + "\n" + text), text: text, blockIndex: nil,
                                     itemID: question.id, titleLength: question.promptText.count))
            }
            for exercise in content.exercises.all {
                let text = exercise.stem.map(\.plainText).joined(separator: " ")
                entries.append(Entry(id: exercise.id, kind: .exercise, unitID: exercise.unitID, title: exercise.title,
                                     folded: Self.fold(exercise.title + "\n" + text), text: text, blockIndex: nil,
                                     itemID: exercise.id, titleLength: exercise.title.count))
            }
        }
    }

    static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }

    /// Results containing every word of `query`, best first: title matches, then whole-phrase
    /// matches, then the rest. A section's text appears at most `perUnit` times.
    public func search(_ query: String, limit: Int = 60, perUnit: Int = 2) -> [Result] {
        let phrase = Self.fold(query.trimmingCharacters(in: .whitespacesAndNewlines))
        let words = phrase.split(whereSeparator: \.isWhitespace).map(String.init)
        guard let first = words.first, first.count >= 2 || words.count > 1 else { return [] }

        var results: [Result] = []
        var perUnitCount: [String: Int] = [:]
        for entry in entries {
            guard words.allSatisfy({ entry.folded.contains($0) }) else { continue }
            let titleFolded = Self.fold(entry.title)
            var score = 0
            if titleFolded.contains(phrase) { score += 100 - min(entry.titleLength, 60) }
            else if words.allSatisfy({ titleFolded.contains($0) }) { score += 50 }
            if entry.folded.contains(phrase) { score += 20 }
            if entry.kind == .definition, titleFolded == phrase { score += 200 }
            if entry.kind == .section, entry.blockIndex != nil {
                guard (perUnitCount[entry.unitID] ?? 0) < perUnit else { continue }
                perUnitCount[entry.unitID, default: 0] += 1
            } else if entry.kind == .section, score == 0 {
                continue                       // a section title without the words
            }
            results.append(Result(id: entry.id, kind: entry.kind, unitID: entry.unitID, title: entry.title,
                                  snippet: Self.snippet(entry.text, around: words), blockIndex: entry.blockIndex,
                                  itemID: entry.itemID, score: score))
        }
        return Array(results.sorted { $0.score > $1.score }.prefix(limit))
    }

    static func snippet(_ text: String, around words: [String], width: Int = 140) -> String {
        let flat = text.replacingOccurrences(of: "\n", with: " ")
        guard let word = words.first,
              let range = flat.range(of: word, options: [.caseInsensitive, .diacriticInsensitive]) else {
            return String(flat.prefix(width))
        }
        let start = flat.index(range.lowerBound, offsetBy: -width / 3, limitedBy: flat.startIndex) ?? flat.startIndex
        let end = flat.index(start, offsetBy: width, limitedBy: flat.endIndex) ?? flat.endIndex
        var result = String(flat[start..<end]).trimmingCharacters(in: .whitespaces)
        if start > flat.startIndex { result = "…" + result }
        if end < flat.endIndex { result += "…" }
        return result
    }
}
