import Foundation
import MarkdownCore

// MARK: - Flashcards

/// A term from a lecture's "Key definitions" section: the term on the front, its definition on the back.
public struct Flashcard: Sendable, Identifiable, Equatable {
    /// `<unitID>#card-<term slug>`, stable while the term's wording stays the same.
    public var id: String
    public var unitID: String
    public var term: [MarkdownInline]
    public var definition: [MarkdownBlock]
    /// A code block or diagram (with an optional caption) shown under the definition.
    public var example: [MarkdownBlock] = []

    public init(id: String, unitID: String, term: [MarkdownInline], definition: [MarkdownBlock],
                example: [MarkdownBlock] = []) {
        self.id = id
        self.unitID = unitID
        self.term = term
        self.definition = definition
        self.example = example
    }

    public var termText: String { term.plainText }

    static func id(unitID: String, term: String) -> String {
        "\(unitID)#card-\(Slugger.baseSlug(term))"
    }
}

/// Which side of a flashcard you're asked to recall from.
public enum CardFace: String, Sendable, CaseIterable, Codable {
    /// See the term, recall the definition.
    case term
    /// See the definition, recall the term.
    case definition
    /// See the definition with a key phrase blanked out, recall the phrase.
    case cloze
}

extension Flashcard {
    static let blank = "______"

    /// The definition with one key phrase hidden (its first bold phrase, else its first code
    /// span that isn't the term itself), and the hidden phrase. Nil when nothing stands out.
    public var cloze: (blocks: [MarkdownBlock], answer: String)? {
        var answer: String?
        let termCode = term.plainText
        func hide(_ inlines: [MarkdownInline]) -> [MarkdownInline] {
            inlines.map { inline in
                guard answer == nil else { return inline }
                switch inline {
                case .strong(let children):
                    answer = children.plainText
                    return .strong([.text(Self.blank)])
                case .emphasis(let children):
                    return .emphasis(hide(children))
                default:
                    return inline
                }
            }
        }
        func hideCode(_ inlines: [MarkdownInline]) -> [MarkdownInline] {
            inlines.map { inline in
                guard answer == nil, case .code(let text) = inline, text != termCode, text.count >= 2 else { return inline }
                answer = text
                return .strong([.text(Self.blank)])
            }
        }
        var blocks = definition
        for pass in 0..<2 {
            for i in blocks.indices where answer == nil {
                if case .paragraph(let inlines) = blocks[i] {
                    blocks[i] = .paragraph(pass == 0 ? hide(inlines) : hideCode(inlines))
                }
            }
        }
        guard let answer, !answer.isEmpty else { return nil }
        return (blocks, answer)
    }

    /// The definition with the term's own words hidden, for cards that ask for the term.
    public var definitionHidingTerm: [MarkdownBlock] {
        let name = term.plainText
        let names = [name] + (name.firstIndex(of: "(").map { [String(name[..<$0]).trimmingCharacters(in: .whitespaces)] } ?? [])
        func hide(_ inlines: [MarkdownInline]) -> [MarkdownInline] {
            inlines.map { inline in
                switch inline {
                case .text(var text):
                    for n in names where n.count >= 3 {
                        text = text.replacingOccurrences(of: n, with: Self.blank, options: [.caseInsensitive])
                    }
                    return .text(text)
                case .code(let text) where names.contains(text):
                    return .code(Self.blank)
                case .strong(let c): return .strong(hide(c))
                case .emphasis(let c): return .emphasis(hide(c))
                default: return inline
                }
            }
        }
        return definition.map { block in
            if case .paragraph(let inlines) = block { return .paragraph(hide(inlines)) }
            return block
        }
    }

    /// The faces this card can be shown with.
    public var faces: [CardFace] {
        cloze == nil ? [.term, .definition] : [.term, .definition, .cloze]
    }

    /// A face for a mixed session: varies from card to card and from day to day, but stays the
    /// same if the card comes round again on the same day.
    public func mixedFace(on day: Day) -> CardFace {
        var hash: UInt64 = 1469598103934665603
        for byte in "\(id)|\(day.year)-\(day.month)-\(day.day)".utf8 { hash = (hash ^ UInt64(byte)) &* 1099511628211 }
        let options = faces
        return options[Int(hash % UInt64(options.count))]
    }
}

extension TrackContent {
    /// Every "Key definitions" term in the track, in study order.
    public var flashcards: [Flashcard] {
        catalog.units.filter { !$0.isReference }.flatMap(flashcards(in:))
    }

    /// The cards of one lecture. Its "Key definitions" section is either a list of
    /// `- **Term**: definition` items, or a heading per term (`##### Term`) with the definition
    /// below it. Both may be mixed.
    public func flashcards(in unit: StudyUnit) -> [Flashcard] {
        let blocks = Array(self.blocks(of: unit))
        guard let start = blocks.firstIndex(where: {
            if case .heading(_, let inlines, _) = $0 { return inlines.plainText.trimmingCharacters(in: .whitespaces).lowercased() == "key definitions" }
            return false
        }), case .heading(let sectionLevel, _, _) = blocks[start] else { return [] }

        var cards: [Flashcard] = []
        var seen: Set<String> = []
        func add(_ term: [MarkdownInline], _ definition: [MarkdownBlock]) {
            guard !definition.isEmpty, !term.plainText.trimmingCharacters(in: .whitespaces).isEmpty else { return }
            let id = Flashcard.id(unitID: unit.id, term: term.plainText)
            guard seen.insert(id).inserted else { return }
            cards.append(Flashcard(id: id, unitID: unit.id, term: term, definition: definition,
                                   example: cardExamples.example(for: id)))
        }

        var term: [MarkdownInline]?
        var definition: [MarkdownBlock] = []
        func flush() {
            if let term { add(term, definition) }
            term = nil
            definition = []
        }
        for block in blocks[(start + 1)...] {
            switch block {
            case .heading(let level, let inlines, _):
                flush()
                if level <= sectionLevel { return cards }
                term = inlines
            case .list(let list) where term == nil:
                for item in list.items {
                    if let (itemTerm, itemDefinition) = Self.definitionItem(item.blocks) { add(itemTerm, itemDefinition) }
                }
            default:
                if term != nil { definition.append(block) }
            }
        }
        flush()
        return cards
    }

    /// An item that starts with a bold span → (term, definition blocks). The first bold span is
    /// the term; the definition is the rest of the item, without a leading colon or dash:
    /// `**Term**: definition…`, `**Term:** definition…`, `**Term** — definition…`, and also
    /// `**Covariant** in `T`: …` or `**AOT** vs **JIT** compilation.`, where the rest is kept whole.
    static func definitionItem(_ blocks: [MarkdownBlock]) -> (term: [MarkdownInline], definition: [MarkdownBlock])? {
        guard case .paragraph(let inlines)? = blocks.first, case .strong(var term)? = inlines.first else { return nil }
        var rest = Array(inlines.dropFirst())
        var hadColon = false
        // A colon inside the bold: `**Term:**`.
        if case .text(let text)? = term.last, text.trimmingCharacters(in: .whitespaces).hasSuffix(":") {
            let trimmed = text.trimmingCharacters(in: .whitespaces).dropLast()
            term[term.count - 1] = .text(String(trimmed))
            if trimmed.isEmpty { term.removeLast() }
            hadColon = true
        }
        // A colon or dash after it: `**Term**: …`, `**Term** — …`.
        if case .text(let text)? = rest.first {
            var body = Substring(text).drop(while: \.isWhitespace)
            if !hadColon, let first = body.first, ":—–-".contains(first) {
                body = body.dropFirst()
            }
            body = body.drop(while: \.isWhitespace)
            if body.isEmpty { rest.removeFirst() } else { rest[0] = .text(String(body)) }
        }
        guard !term.isEmpty else { return nil }
        var definition: [MarkdownBlock] = rest.isEmpty ? [] : [.paragraph(rest)]
        definition += blocks.dropFirst()
        return definition.isEmpty ? nil : (term, definition)
    }
}

/// Examples for flashcards, read from a file where `## lecture-NN` (the lecture's anchor or unit
/// ID) opens a lecture and `### Term` names one of its Key definitions; the blocks under it are
/// that card's example.
public struct CardExampleSet: Sendable {
    public private(set) var byCardID: [String: [MarkdownBlock]] = [:]

    public init() {}

    public var count: Int { byCardID.count }

    public func example(for cardID: String) -> [MarkdownBlock] { byCardID[cardID] ?? [] }

    /// Parses `source` against `content`. Problems (unknown lecture, unknown term, empty or
    /// duplicate example) are returned so tests can catch them.
    public static func parse(_ source: String, content: TrackContent) -> (set: CardExampleSet, problems: [String]) {
        let document = MarkdownParser.parse(source)
        var set = CardExampleSet()
        var problems: [String] = []
        var unit: StudyUnit?
        var unitName = ""
        var terms: Set<String> = []
        var term: String?
        var blocks: [MarkdownBlock] = []

        func flush() {
            defer { term = nil; blocks = [] }
            guard let term else { return }
            guard let unit else { problems.append("\(unitName) › \(term): unknown lecture"); return }
            let id = Flashcard.id(unitID: unit.id, term: term)
            guard terms.contains(id) else { problems.append("\(unit.id) › \(term): no such card"); return }
            guard !blocks.isEmpty else { problems.append("\(unit.id) › \(term): empty example"); return }
            guard set.byCardID[id] == nil else { problems.append("\(unit.id) › \(term): duplicate"); return }
            set.byCardID[id] = blocks
        }

        for block in document.blocks {
            switch block {
            case .heading(let level, let inlines, _) where level <= 2:
                flush()
                unitName = inlines.plainText.trimmingCharacters(in: .whitespaces)
                unit = level == 1 ? nil
                    : content.catalog.units.first { $0.id == unitName || $0.id.hasSuffix("/" + unitName) }
                        ?? content.unit(forAnchor: unitName)
                terms = Set(unit.map { content.flashcards(in: $0).map(\.id) } ?? [])
            case .heading(3, let inlines, _):
                flush()
                term = inlines.plainText.trimmingCharacters(in: .whitespaces)
            default:
                if term != nil { blocks.append(block) }
            }
        }
        flush()
        return (set, problems)
    }
}

/// Spaced repetition for flashcards: a card comes back after 1, 3, 7, 16, 35 and 80 days while
/// you know it, and starts over when you miss it.
public struct CardScheduler: Sendable {
    public static let intervals = [1, 3, 7, 16, 35, 80]

    public var calendar: Calendar

    public init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    /// The card's schedule, or nil if it has never been graded.
    public func state(of cardID: String, log: StudyLog) -> RecallState? {
        guard let grades = log.itemGrades[cardID], let first = grades.first else { return nil }
        var state = RecallState(stage: 0, last: first.day, isActive: true)
        for entry in grades { state.apply(entry.grade, on: entry.day) }
        return state
    }

    public func isDue(_ cardID: String, on day: Day, log: StudyLog) -> Bool {
        guard let state = state(of: cardID, log: log) else { return false }
        return state.dueDay(intervals: Self.intervals, calendar: calendar).map { $0 <= day } ?? false
    }

    /// Cards for a session on `day`: due cards first (most overdue first), then up to `newLimit`
    /// cards never seen before, from lectures you've studied, in study order.
    public func session(from cards: [Flashcard], on day: Day, log: StudyLog, newLimit: Int = 10, limit: Int = 30) -> [Flashcard] {
        var due: [(overdue: Int, index: Int, card: Flashcard)] = []
        var fresh: [Flashcard] = []
        for (index, card) in cards.enumerated() {
            if let state = state(of: card.id, log: log) {
                if let dueDay = state.dueDay(intervals: Self.intervals, calendar: calendar), dueDay <= day {
                    due.append((dueDay.days(until: day, calendar: calendar), index, card))
                }
            } else if log.isLearned(card.unitID), fresh.count < newLimit {
                fresh.append(card)
            }
        }
        due.sort { $0.overdue != $1.overdue ? $0.overdue > $1.overdue : $0.index < $1.index }
        return Array((due.map(\.card) + fresh).prefix(limit))
    }

    /// How many cards a session on `day` would start with.
    public func dueCount(from cards: [Flashcard], on day: Day, log: StudyLog) -> (due: Int, new: Int) {
        var due = 0, new = 0
        for card in cards {
            if let state = state(of: card.id, log: log) {
                if let dueDay = state.dueDay(intervals: Self.intervals, calendar: calendar), dueDay <= day { due += 1 }
            } else if log.isLearned(card.unitID) {
                new += 1
            }
        }
        return (due, new)
    }
}

// MARK: - Interview questions

/// A question and its model answer from an interview guide.
///
/// Two layouts are read. In an interview track every `####` heading under a `###` section is a
/// question, and its model answer is the `<details><summary>Answer</summary>…</details>` block
/// that follows (anything between the heading and that block, such as code to read, is shown
/// with the question). Elsewhere, a `####` heading under a "… Questions" section is a question
/// answered by the blocks below it, and so is a paragraph that starts with a bold question.
public struct InterviewQuestion: Sendable, Identifiable, Equatable {
    /// `<unitID>#q-<question slug>`.
    public var id: String
    public var unitID: String
    public var prompt: [MarkdownInline]
    /// Code or text that belongs to the question, shown under it before the answer.
    public var stem: [MarkdownBlock] = []
    public var answer: [MarkdownBlock]

    public init(id: String, unitID: String, prompt: [MarkdownInline], stem: [MarkdownBlock] = [], answer: [MarkdownBlock]) {
        self.id = id
        self.unitID = unitID
        self.prompt = prompt
        self.stem = stem
        self.answer = answer
    }

    public var promptText: String { prompt.plainText }
}

extension TrackContent {
    public var interviewQuestions: [InterviewQuestion] {
        catalog.units.filter { !$0.isReference }.flatMap(interviewQuestions(in:))
    }

    public func interviewQuestions(in unit: StudyUnit) -> [InterviewQuestion] {
        let everyHeadingIsAQuestion = unit.track.kind == .interview
        var questions: [InterviewQuestion] = []
        var prompt: [MarkdownInline]?
        var body: [MarkdownBlock] = []
        /// Heading level of the open question, or nil for a bold-paragraph question.
        var promptLevel: Int?
        var sectionTitle = ""
        var seen: Set<String> = []

        func flush() {
            defer { prompt = nil; body = []; promptLevel = nil }
            guard let prompt else { return }
            var stem: [MarkdownBlock] = []
            var answer = body
            // The model answer in a collapsible block: what comes before it belongs to the question.
            if let index = body.firstIndex(where: { if case .details = $0 { true } else { false } }),
               case .details(_, let children, _) = body[index] {
                stem = Array(body[..<index])
                answer = children + body[(index + 1)...]
            }
            guard !answer.isEmpty else { return }
            let slug = Slugger.baseSlug(prompt.plainText)
            var id = "\(unit.id)#q-\(slug)"
            var n = 2
            while seen.contains(id) { id = "\(unit.id)#q-\(slug)-\(n)"; n += 1 }
            seen.insert(id)
            questions.append(InterviewQuestion(id: id, unitID: unit.id, prompt: prompt, stem: stem, answer: answer))
        }

        for block in blocks(of: unit) {
            switch block {
            case .heading(let level, let inlines, _):
                if let open = promptLevel, level > open {
                    body.append(block)                // a subheading inside an answer
                    continue
                }
                flush()
                if level == 3 { sectionTitle = inlines.plainText.lowercased() }
                if level == 4, everyHeadingIsAQuestion || sectionTitle.contains("question") {
                    prompt = inlines
                    promptLevel = level
                }
            case .paragraph(let inlines):
                if let (question, rest) = Self.boldQuestion(inlines) {
                    flush()
                    prompt = question
                    if !rest.isEmpty { body.append(.paragraph(rest)) }
                } else if prompt != nil {
                    body.append(block)
                }
            default:
                if prompt != nil { body.append(block) }
            }
        }
        flush()
        return questions
    }

    /// `**Question?** answer…` → (question, answer inlines).
    static func boldQuestion(_ inlines: [MarkdownInline]) -> (question: [MarkdownInline], rest: [MarkdownInline])? {
        guard case .strong(let question)? = inlines.first,
              question.plainText.trimmingCharacters(in: .whitespaces).hasSuffix("?") else { return nil }
        var rest = Array(inlines.dropFirst())
        while let first = rest.first {
            switch first {
            case .softBreak, .lineBreak:
                rest.removeFirst()
            case .text(let text) where text.allSatisfy(\.isWhitespace):
                rest.removeFirst()
            case .text(let text):
                rest[0] = .text(String(text.drop(while: \.isWhitespace)))
                return (question, rest)
            default:
                return (question, rest)
            }
        }
        return (question, rest)
    }
}

// MARK: - Exercises

/// A multiple-choice exercise for a lecture, checked by the app.
public struct Exercise: Sendable, Identifiable, Equatable {
    /// `<unitID>#ex-<n>`, numbered from 1 in file order.
    public var id: String
    public var unitID: String
    /// "Predict the output", or the question itself.
    public var title: String
    /// Code and text shown before the options.
    public var stem: [MarkdownBlock]
    public var options: [[MarkdownBlock]]
    public var correctIndex: Int
    /// Why the answer is right, shown after checking.
    public var explanation: [MarkdownBlock]
}

/// Exercises for a track, read from their own Markdown file:
///
/// ```markdown
/// ## lecture-01              ← the lecture's anchor (or its unit ID)
/// ### Predict the output     ← one exercise; the heading is its title
/// ```rust
/// println!("{}", std::mem::size_of::<u16>());
/// ```
/// - [ ] 1
/// - [x] 2                    ← the correct option is checked
/// - [ ] 4
///
/// Explanation…
/// ```
public struct ExerciseSet: Sendable {
    public private(set) var byUnit: [String: [Exercise]] = [:]

    public init() {}

    public var isEmpty: Bool { byUnit.isEmpty }
    public var all: [Exercise] { byUnit.values.flatMap { $0 } }

    public func exercises(in unitID: String) -> [Exercise] { byUnit[unitID] ?? [] }

    /// Parses `source` against `content`. Problems (unknown lecture, missing options, not exactly
    /// one correct option) are returned so tests can catch them.
    public static func parse(_ source: String, content: TrackContent) -> (set: ExerciseSet, problems: [String]) {
        let document = MarkdownParser.parse(source)
        var set = ExerciseSet()
        var problems: [String] = []
        var unit: StudyUnit?
        var unitName = ""
        var title: String?
        var blocks: [MarkdownBlock] = []

        func flush() {
            defer { title = nil; blocks = [] }
            guard let title else { return }
            guard let unit else { problems.append("\(unitName) › \(title): unknown lecture"); return }
            guard let listIndex = blocks.firstIndex(where: {
                if case .list(let list) = $0 { return list.items.contains { $0.checkbox != nil } }
                return false
            }), case .list(let list) = blocks[listIndex] else {
                problems.append("\(unit.id) › \(title): no options"); return
            }
            let correct = list.items.indices.filter { list.items[$0].checkbox == true }
            guard correct.count == 1, list.items.count >= 2 else {
                problems.append("\(unit.id) › \(title): needs one correct option of at least two"); return
            }
            let number = (set.byUnit[unit.id]?.count ?? 0) + 1
            set.byUnit[unit.id, default: []].append(Exercise(
                id: "\(unit.id)#ex-\(number)", unitID: unit.id, title: title,
                stem: Array(blocks[..<listIndex]), options: list.items.map(\.blocks),
                correctIndex: correct[0], explanation: Array(blocks[(listIndex + 1)...])))
        }

        for block in document.blocks {
            switch block {
            case .heading(let level, let inlines, _) where level <= 2:
                flush()
                unitName = inlines.plainText.trimmingCharacters(in: .whitespaces)
                unit = level == 1 ? nil
                    : content.catalog.units.first { $0.id == unitName || $0.id.hasSuffix("/" + unitName) }
                        ?? content.unit(forAnchor: unitName)
            case .heading(3, let inlines, _):
                flush()
                title = inlines.plainText.trimmingCharacters(in: .whitespaces)
            default:
                if title != nil { blocks.append(block) }
            }
        }
        flush()
        return (set, problems)
    }
}

// MARK: - Offline references

extension TrackContent {
    /// Web Markdown documents the track links to (GitHub READMEs and docs, RFCs and other
    /// Markdown files), as the raw files the reader downloads. Each once, in document order,
    /// without fragments.
    public var referencedDocuments: [URL] {
        var seen: Set<URL> = []
        var result: [URL] = []
        func visit(_ inlines: [MarkdownInline]) {
            for inline in inlines {
                switch inline {
                case .link(let destination, _, let content):
                    if let url = URL(string: destination), let document = RemoteMarkdown.documentURL(for: url) {
                        var components = URLComponents(url: document, resolvingAgainstBaseURL: false)
                        components?.fragment = nil
                        if let clean = components?.url, seen.insert(clean).inserted { result.append(clean) }
                    }
                    visit(content)
                case .emphasis(let content), .strong(let content), .strikethrough(let content):
                    visit(content)
                default:
                    break
                }
            }
        }
        func visit(_ blocks: [MarkdownBlock]) {
            for block in blocks {
                switch block {
                case .heading(_, let content, _), .paragraph(let content):
                    visit(content)
                case .blockQuote(let children, _), .container(_, let children):
                    visit(children)
                case .list(let list):
                    list.items.forEach { visit($0.blocks) }
                case .table(let table):
                    table.header.forEach(visit)
                    table.rows.forEach { $0.forEach(visit) }
                case .footnote(let footnote):
                    visit(footnote.blocks)
                case .details(let summary, let children, _):
                    visit(summary)
                    visit(children)
                case .definitionList(let items):
                    for item in items {
                        visit(item.term)
                        item.definitions.forEach(visit)
                    }
                case .admonition(let admonition):
                    visit(admonition.title)
                    visit(admonition.blocks)
                case .tabs(let tabs, _):
                    for tab in tabs {
                        visit(tab.title)
                        visit(tab.blocks)
                    }
                case .codeBlock, .thematicBreak, .html, .frontMatter:
                    break
                }
            }
        }
        visit(document.blocks)
        return result
    }
}
