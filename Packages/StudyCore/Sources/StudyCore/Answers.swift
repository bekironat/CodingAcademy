import Foundation
import MarkdownCore

/// Model answers for the questions a lecture asks ("Check your understanding", "Discussion question").
///
/// The answers live in their own Markdown file so the lecture file stays an unmodified copy of
/// the source and can be replaced with a new revision. The file is laid out as:
///
/// ```markdown
/// ## week-06                      ← the lecture's anchor (or its unit ID)
/// ### Check your understanding    ← the lecture's question heading, matched by text
/// 1. …answer to question 1…
/// ### Discussion question
/// …
/// ```
public struct AnswerSection: Sendable, Equatable {
    /// The question heading these answers belong to, as written in the answers file.
    public var title: String
    public var blocks: [MarkdownBlock]
}

public struct AnswerKey: Sendable {
    /// Unit ID → index of the lecture block the answers follow → answers.
    var placements: [String: [Int: AnswerSection]] = [:]

    public init() {}

    public var isEmpty: Bool { placements.isEmpty }

    /// Answers to show after `blockIndex`, which is the last block of a question section.
    public func answers(after blockIndex: Int, in unit: StudyUnit) -> AnswerSection? {
        placements[unit.id]?[blockIndex]
    }

    /// Every answer section for a unit, keyed by the block it follows.
    public func answers(for unit: StudyUnit) -> [Int: AnswerSection] {
        placements[unit.id] ?? [:]
    }

    /// Matches `source` against the lecture blocks in `content`. Answers whose lecture or question
    /// heading can't be found are listed in `unmatched` so tests can catch typos.
    public static func build(_ source: String, content: TrackContent) -> (key: AnswerKey, unmatched: [String]) {
        let document = MarkdownParser.parse(source)
        var key = AnswerKey()
        var unmatched: [String] = []

        // Split the answers file into (unit heading, question heading, blocks).
        var unit: StudyUnit?
        var unitName = ""
        var question: String?
        var collected: [MarkdownBlock] = []

        func flush() {
            defer { question = nil; collected = [] }
            guard let title = question, !collected.isEmpty else { return }
            guard let unit else {
                unmatched.append("\(unitName) › \(title)")
                return
            }
            guard let end = questionSectionEnd(title, in: unit, content: content) else {
                unmatched.append("\(unit.id) › \(title)")
                return
            }
            key.placements[unit.id, default: [:]][end] = AnswerSection(title: title, blocks: collected)
        }

        for block in document.blocks {
            switch block {
            case .heading(let level, let inlines, _) where level <= 2:
                flush()
                unitName = inlines.plainText.trimmingCharacters(in: .whitespaces)
                unit = content.catalog.units.first { $0.id == unitName || $0.id.hasSuffix("/" + unitName) }
                    ?? content.unit(forAnchor: unitName)
                if level == 1 { unit = nil; unitName = "" }
            case .heading(3, let inlines, _):
                flush()
                question = inlines.plainText.trimmingCharacters(in: .whitespaces)
            default:
                if question != nil { collected.append(block) }
            }
        }
        flush()
        return (key, unmatched)
    }

    /// Index of the last block of the section headed `title` inside `unit`.
    static func questionSectionEnd(_ title: String, in unit: StudyUnit, content: TrackContent) -> Int? {
        let wanted = normalized(title)
        let blocks = content.document.blocks
        let range = unit.blocks.clamped(to: 0..<blocks.count)
        guard let start = range.first(where: {
            if case .heading(_, let inlines, _) = blocks[$0] { return normalized(inlines.plainText) == wanted }
            return false
        }), case .heading(let level, _, _) = blocks[start] else { return nil }

        var end = start
        for index in (start + 1)..<range.upperBound {
            if case .heading(let next, _, _) = blocks[index], next <= level { break }
            end = index
        }
        return end
    }

    static func normalized(_ title: String) -> String {
        title.trimmingCharacters(in: CharacterSet(charactersIn: ": ").union(.whitespaces)).lowercased()
    }
}
