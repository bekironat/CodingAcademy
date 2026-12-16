import Foundation
import MarkdownCore

/// Turns the first mention of each Key definitions term in a unit into a link to its flashcard,
/// so a later lecture can show what an earlier one defined. Links use `glossary:<card ID>`.
public struct Glossary: Sendable {
    public static let linkPrefix = "glossary:"

    /// Single words too common in ordinary prose to link on their own.
    static let everyday: Set<String> = [
        "size", "count", "capacity", "move", "binding", "cursor", "metadata", "page", "pipe",
        "constructor", "destructor", "assembly", "generation", "module", "import", "export",
        "capability", "bridge", "state", "tick", "batch", "latency", "throughput", "vector", "basis",
        "device", "grid", "barrier", "reduction", "attachment", "completion", "percentile",
        "bottleneck", "boundary", "contract", "adapter", "oracle", "tolerance", "identity",
        "lifetime", "proposal", "placement", "flexibility", "preference", "transaction",
        "interpolation", "transition", "coordinator", "entity", "transform", "placeholder",
        "component", "system", "resource", "clone", "part", "ray", "anchor", "allocation",
        "initialization", "assignment", "callback", "invariant", "clipping", "normalization",
        "framing", "readiness", "determinism", "alignment", "list", "status", "layout",
        "deallocation", "deinitialization", "instancing", "representable", "consuming",
        "borrowing", "padding",
    ]

    struct Entry: Sendable {
        var cardID: String
        /// Position of the defining lecture in study order.
        var order: Int
    }

    /// Lowercased word sequences → definitions, keyed by their first word.
    private var phrases: [String: [(words: [String], entries: [Entry])]] = [:]
    /// Code spans (`@State`, `.task(id:)`) → definitions. Dotted names match ignoring case.
    private var code: [String: [Entry]] = [:]
    private var order: [String: Int] = [:]
    public private(set) var cards: [String: Flashcard] = [:]

    public init() {}

    public init(cards: [Flashcard], catalog: TrackCatalog) {
        for (index, unit) in catalog.units.enumerated() { order[unit.id] = index }
        var phraseEntries: [[String]: [Entry]] = [:]
        for card in cards {
            self.cards[card.id] = card
            let entry = Entry(cardID: card.id, order: order[card.unitID] ?? 0)
            for form in Self.forms(of: card.term) {
                switch form {
                case .code(let text):
                    code[Self.codeKey(text), default: []].append(entry)
                case .words(let words):
                    if words.count == 1, Self.everyday.contains(words[0]) { continue }
                    phraseEntries[words, default: []].append(entry)
                }
            }
        }
        for (words, entries) in phraseEntries {
            phrases[words[0], default: []].append((words, entries.sorted { $0.order < $1.order }))
        }
        for key in phrases.keys { phrases[key]?.sort { $0.words.count > $1.words.count } }   // longest first
        for key in code.keys { code[key]?.sort { $0.order < $1.order } }
    }

    public var isEmpty: Bool { cards.isEmpty }

    /// The card a `glossary:` link destination points to.
    public func card(forDestination destination: String) -> Flashcard? {
        guard destination.hasPrefix(Self.linkPrefix) else { return nil }
        return cards[String(destination.dropFirst(Self.linkPrefix.count))]
    }

    /// `blocks` with the first mention of each term linked, and the cards linked, in order.
    /// The unit's own Key definitions section, headings and code blocks are left alone.
    public func link(_ blocks: some Sequence<MarkdownBlock>, in unit: StudyUnit) -> (blocks: [MarkdownBlock], cardIDs: [String]) {
        var linker = Linker(glossary: self, unitOrder: order[unit.id] ?? Int.max)
        var out: [MarkdownBlock] = []
        var skipBelowLevel: Int?
        for block in blocks {
            if case .heading(let level, let inlines, _) = block {
                if let skip = skipBelowLevel, level <= skip { skipBelowLevel = nil }
                if inlines.plainText.lowercased() == "key definitions" { skipBelowLevel = level }
                out.append(block)
            } else if skipBelowLevel != nil {
                out.append(block)
            } else {
                out.append(linker.block(block))
            }
        }
        return (out, linker.used)
    }

    // MARK: Matching

    enum Form: Equatable { case code(String), words([String]) }

    /// The ways a term can appear in text: `A`, `B` and `C` for "`A`, `B`, `C`" or "A / B / C",
    /// the name and the abbreviation for "Level of detail (LOD)", and the base name of a function.
    static func forms(of term: [MarkdownInline]) -> [Form] {
        var forms: [Form] = []
        let codeParts = term.compactMap { if case .code(let text) = $0 { text } else { nil } }
        if !codeParts.isEmpty {
            for part in codeParts {
                forms.append(.code(part))
                if let paren = part.firstIndex(of: "("), paren > part.startIndex {
                    forms.append(.code(String(part[..<paren])))
                }
            }
            return forms
        }
        let text = term.plainText
        if text.contains("."), !text.contains(" ") {          // Entity.observable
            return [.code(text)]
        }
        if !text.contains(" ") { forms.append(.code(text)) }      // `EntityQuery`, `Span`, `errno`
        var names = [text]
        if let open = text.firstIndex(of: "("), let close = text.lastIndex(of: ")"), open < close {
            names = [String(text[..<open]), String(text[text.index(after: open)..<close])]
        }
        for name in names {
            let words = Self.words(in: name).map(\.word)
            if !words.isEmpty { forms.append(.words(words)) }
            let trimmed = name.trimmingCharacters(in: .whitespaces)
            if name != text, !trimmed.contains(" "), !trimmed.isEmpty { forms.append(.code(trimmed)) }   // `LOD`
        }
        return forms
    }

    static func codeKey(_ code: String) -> String {
        code.contains(".") ? code.lowercased() : code
    }

    static func words(in text: String) -> [(word: String, range: Range<String.Index>)] {
        var result: [(String, Range<String.Index>)] = []
        var start: String.Index?
        var index = text.startIndex
        func isWordCharacter(_ c: Character) -> Bool { c.isLetter || c.isNumber || c == "_" }
        while index < text.endIndex {
            if isWordCharacter(text[index]) {
                if start == nil { start = index }
            } else if let s = start {
                result.append((text[s..<index].lowercased(), s..<index))
                start = nil
            }
            index = text.index(after: index)
        }
        if let s = start { result.append((text[s...].lowercased(), s..<text.endIndex)) }
        return result
    }

    /// The definition to link from a unit: the latest one at or before it, else the first.
    func pick(_ entries: [Entry], unitOrder: Int) -> Entry? {
        entries.last { $0.order <= unitOrder } ?? entries.first
    }

    struct Linker {
        let glossary: Glossary
        let unitOrder: Int
        var linkedCards: Set<String> = []
        var used: [String] = []

        mutating func block(_ block: MarkdownBlock) -> MarkdownBlock {
            switch block {
            case .paragraph(let inlines):
                return .paragraph(self.inlines(inlines))
            case .blockQuote(let blocks, let callout):
                return .blockQuote(blocks.map { self.block($0) }, callout: callout)
            case .list(var list):
                for i in list.items.indices { list.items[i].blocks = list.items[i].blocks.map { self.block($0) } }
                return .list(list)
            case .table(var table):
                for r in table.rows.indices {
                    for c in table.rows[r].indices { table.rows[r][c] = self.inlines(table.rows[r][c]) }
                }
                return .table(table)
            case .container(let alignment, let blocks):
                return .container(alignment: alignment, blocks: blocks.map { self.block($0) })
            case .details(let summary, let blocks, let isOpen):
                return .details(summary: summary, blocks: blocks.map { self.block($0) }, isOpen: isOpen)
            default:
                return block
            }
        }

        mutating func inlines(_ inlines: [MarkdownInline]) -> [MarkdownInline] {
            var out: [MarkdownInline] = []
            for inline in inlines {
                switch inline {
                case .text(let text):
                    out.append(contentsOf: self.text(text))
                case .code(let text):
                    if let entries = glossary.code[Glossary.codeKey(text)],
                       let entry = glossary.pick(entries, unitOrder: unitOrder),
                       !linkedCards.contains(entry.cardID) {
                        out.append(link(entry, [.code(text)]))
                    } else {
                        out.append(inline)
                    }
                case .emphasis(let children): out.append(.emphasis(self.inlines(children)))
                case .strong(let children): out.append(.strong(self.inlines(children)))
                default: out.append(inline)
                }
            }
            return out
        }

        mutating func link(_ entry: Glossary.Entry, _ content: [MarkdownInline]) -> MarkdownInline {
            linkedCards.insert(entry.cardID)
            used.append(entry.cardID)
            return .link(destination: Glossary.linkPrefix + entry.cardID, title: nil, content: content)
        }

        mutating func text(_ text: String) -> [MarkdownInline] {
            let words = Glossary.words(in: text)
            var out: [MarkdownInline] = []
            var cursor = text.startIndex
            var i = 0
            while i < words.count {
                var matched: (length: Int, entry: Glossary.Entry)?
                if let candidates = glossary.phrases[words[i].word] ?? glossary.phrases[singular(words[i].word)] {
                    for candidate in candidates where i + candidate.words.count <= words.count {
                        let n = candidate.words.count
                        let ok = (0..<n).allSatisfy { k in
                            let word = words[i + k].word
                            return word == candidate.words[k] || (k == n - 1 && singular(word) == candidate.words[k])
                        }
                        // Words must be separated by spaces or hyphens only.
                        let contiguous = (1..<max(n, 1)).allSatisfy { k in
                            let gap = text[words[i + k - 1].range.upperBound..<words[i + k].range.lowerBound]
                            return !gap.isEmpty && gap.allSatisfy { $0 == " " || $0 == "-" }
                        }
                        guard ok, contiguous, let entry = glossary.pick(candidate.entries, unitOrder: unitOrder),
                              !linkedCards.contains(entry.cardID) else { continue }
                        matched = (n, entry)
                        break
                    }
                }
                if let (length, entry) = matched {
                    let range = words[i].range.lowerBound..<words[i + length - 1].range.upperBound
                    if cursor < range.lowerBound { out.append(.text(String(text[cursor..<range.lowerBound]))) }
                    out.append(link(entry, [.text(String(text[range]))]))
                    cursor = range.upperBound
                    i += length
                } else {
                    i += 1
                }
            }
            if cursor < text.endIndex { out.append(.text(String(text[cursor...]))) }
            return out.isEmpty ? [.text(text)] : out
        }

        func singular(_ word: String) -> String {
            if word.hasSuffix("ies"), word.count > 4 { return String(word.dropLast(3)) + "y" }
            if word.hasSuffix("es"), word.count > 4, ["s", "x", "h"].contains(word.dropLast(2).last.map(String.init) ?? "") {
                return String(word.dropLast(2))
            }
            if word.hasSuffix("s"), !word.hasSuffix("ss"), word.count > 3 { return String(word.dropLast()) }
            return word
        }
    }
}
