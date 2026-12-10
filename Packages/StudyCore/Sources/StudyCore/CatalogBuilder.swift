import Foundation
import MarkdownCore

/// How a Markdown file is cut into study units.
public struct TrackSpec: Sendable {
    public var track: Track
    /// Heading level that starts a group (phase / part).
    public var groupLevel: Int
    /// Heading level that starts a unit (lecture / section).
    public var unitLevel: Int
    /// Sections dropped entirely, matched case-insensitively (tables of contents).
    public var skipTitles: Set<String>
    /// Sections kept as one unscheduled reference unit each, children included.
    public var referenceTitles: Set<String>
    /// Ignore a leading level-1 document title.
    public var skipDocumentTitle: Bool
    /// Study pace used for time estimates. Code and dense prose are slow to study.
    public var wordsPerMinute: Double
    /// Every unit is reference material (the cheat sheet): browsable, never scheduled.
    public var allReference: Bool

    public init(track: Track, groupLevel: Int = 2, unitLevel: Int = 3, skipTitles: Set<String> = ["Contents"],
                referenceTitles: Set<String> = [], skipDocumentTitle: Bool = true, wordsPerMinute: Double,
                allReference: Bool = false) {
        self.track = track
        self.groupLevel = groupLevel
        self.unitLevel = unitLevel
        self.skipTitles = Set(skipTitles.map { $0.lowercased() })
        self.referenceTitles = Set(referenceTitles.map { $0.lowercased() })
        self.skipDocumentTitle = skipDocumentTitle
        self.wordsPerMinute = wordsPerMinute
        self.allReference = allReference
    }

    /// Every track uses the same layout, so one authoring guide covers all of them
    /// (see `Content/AUTHORING.md`): a `#` document title, `##` parts or phases as groups,
    /// and `###` lessons, lectures or sections as units. Only the study pace differs: it allows
    /// for typing the examples, doing the exercises and answering questions out loud.
    public static func spec(for track: Track) -> TrackSpec {
        let reference: Set<String> = ["How to use this guide", "References", "Further reading"]
        return switch track.kind {
        case .intro:
            TrackSpec(track: track, referenceTitles: reference, wordsPerMinute: 40)
        case .cheatsheet:
            TrackSpec(track: track, referenceTitles: reference, wordsPerMinute: 80, allReference: true)
        case .interview:
            TrackSpec(track: track, referenceTitles: reference, wordsPerMinute: 45)
        case .deepDive:
            TrackSpec(track: track, referenceTitles: reference, wordsPerMinute: 30)
        }
    }
}

/// A track's parsed document and the units cut from it.
public struct TrackContent: Sendable {
    public var catalog: TrackCatalog
    public var document: MarkdownDocument
    /// Model answers to the lecture questions, if the track has an answers file.
    public var answers = AnswerKey()
    /// Multiple-choice exercises for the lectures, if the track has an exercises file.
    public var exercises = ExerciseSet()
    /// Code and diagram examples for flashcards, if the track has a card-examples file.
    public var cardExamples = CardExampleSet()

    /// Reads an answers file (see `AnswerKey`) and attaches it. Returns answers that didn't match.
    @discardableResult
    public mutating func attachAnswers(_ source: String) -> [String] {
        let (key, unmatched) = AnswerKey.build(source, content: self)
        answers = key
        return unmatched
    }

    /// Reads a card-examples file (see `CardExampleSet`) and attaches it. Returns problems found.
    @discardableResult
    public mutating func attachCardExamples(_ source: String) -> [String] {
        let (set, problems) = CardExampleSet.parse(source, content: self)
        cardExamples = set
        return problems
    }

    /// Reads an exercises file (see `ExerciseSet`) and attaches it. Returns problems found.
    @discardableResult
    public mutating func attachExercises(_ source: String) -> [String] {
        let (set, problems) = ExerciseSet.parse(source, content: self)
        exercises = set
        return problems
    }

    public func blocks(of unit: StudyUnit) -> ArraySlice<MarkdownBlock> {
        let range = unit.blocks.clamped(to: 0..<document.blocks.count)
        return document.blocks[range]
    }

    /// The unit that holds `anchor` (a heading slug or `<a id>`).
    public func unit(forAnchor anchor: String) -> StudyUnit? {
        let decoded = anchor.removingPercentEncoding ?? anchor
        guard let block = document.anchors[decoded]
            ?? document.anchors[decoded.lowercased()]
            ?? document.anchors[Slugger.baseSlug(decoded)] else { return nil }
        return catalog.unit(containingBlock: block)
    }
}

public enum CatalogBuilder {
    public static func build(_ source: String, spec: TrackSpec) -> TrackContent {
        let document = MarkdownParser.parse(source)
        let catalog = build(document: document, source: source, spec: spec)
        return TrackContent(catalog: catalog, document: document)
    }

    static func build(document: MarkdownDocument, source: String, spec: TrackSpec) -> TrackCatalog {
        let heads = document.outline.filter { $0.level <= spec.unitLevel }
        let blocks = document.blocks
        let subtitles = contentsSubtitles(source)

        /// A heading's section starts at any `<a id>` anchors written just above it.
        func start(_ i: Int) -> Int {
            var index = heads[i].blockIndex
            while index > 0, case .html(let html) = blocks[index - 1], html.lowercased().contains("<a ") {
                index -= 1
            }
            return index
        }
        /// Index of the first heading after `i` at the same or a higher level.
        func sectionEndHead(_ i: Int) -> Int {
            var j = i + 1
            while j < heads.count, heads[j].level > heads[i].level { j += 1 }
            return j
        }
        func blockStart(ofHead j: Int) -> Int { j < heads.count ? start(j) : blocks.count }
        func key(_ title: String) -> String { title.trimmingCharacters(in: .whitespaces).lowercased() }

        var units: [StudyUnit] = []
        var groups: [UnitGroup] = []
        var orientation = UnitGroup(id: "\(spec.track.id)/start-here", label: "", title: "Start Here", unitIDs: [])
        var reference = UnitGroup(id: "\(spec.track.id)/reference", label: "", title: "Reference", unitIDs: [])
        var currentGroup: Int?
        var usedIDs: Set<String> = []

        func addUnit(head i: Int, range: Range<Int>, isReference: Bool) {
            let (label, title) = splitTitle(heads[i].title, isGroup: false)
            var id = "\(spec.track.id)/" + (explicitAnchor(before: heads[i].blockIndex, in: blocks)
                ?? Slugger.baseSlug(title.isEmpty ? heads[i].title : title))
            if usedIDs.contains(id) {
                var n = 2
                while usedIDs.contains("\(id)-\(n)") { n += 1 }
                id = "\(id)-\(n)"
            }
            usedIDs.insert(id)
            let words = blocks[range].reduce(0) { $0 + wordCount($1.plainText) }
            let minutes = max(2, Int((Double(words) / spec.wordsPerMinute).rounded(.up)))
            let groupID: String
            if isReference {
                groupID = reference.id
                reference.unitIDs.append(id)
            } else if let currentGroup {
                groupID = groups[currentGroup].id
                groups[currentGroup].unitIDs.append(id)
            } else {
                groupID = orientation.id
                orientation.unitIDs.append(id)
            }
            units.append(StudyUnit(id: id, track: spec.track, label: label, title: title, groupID: groupID,
                                   minutes: minutes, isReference: isReference || spec.allReference, blocks: range))
        }

        var i = 0
        while i < heads.count {
            let head = heads[i]
            if i == 0, spec.skipDocumentTitle, head.level == 1 { i += 1; continue }
            if head.level < spec.groupLevel { i += 1; continue }
            let end = sectionEndHead(i)
            let title = key(head.title)
            if spec.skipTitles.contains(title) { i = end; continue }
            if spec.referenceTitles.contains(title) {
                addUnit(head: i, range: start(i)..<blockStart(ofHead: end), isReference: true)
                i = end
                continue
            }
            if head.level == spec.groupLevel {
                let hasUnits = heads[(i + 1)..<end].contains {
                    $0.level == spec.unitLevel && !spec.skipTitles.contains(key($0.title)) && !spec.referenceTitles.contains(key($0.title))
                }
                if hasUnits {
                    let (label, groupTitle) = splitTitle(head.title, isGroup: true)
                    groups.append(UnitGroup(id: "\(spec.track.id)/\(Slugger.baseSlug(head.title))",
                                            label: label, title: subtitles[head.title] ?? groupTitle, unitIDs: []))
                    currentGroup = groups.count - 1
                    i += 1
                } else {
                    addUnit(head: i, range: start(i)..<blockStart(ofHead: end), isReference: false)
                    i = end
                }
                continue
            }
            if head.level == spec.unitLevel {
                addUnit(head: i, range: start(i)..<blockStart(ofHead: i + 1), isReference: false)
            }
            i += 1
        }

        var allGroups = groups.filter { !$0.unitIDs.isEmpty }
        if !orientation.unitIDs.isEmpty { allGroups.insert(orientation, at: 0) }
        if !reference.unitIDs.isEmpty { allGroups.append(reference) }
        // Study order follows group order, so orientation comes first and reference last.
        let order = Dictionary(uniqueKeysWithValues: allGroups.flatMap(\.unitIDs).enumerated().map { ($1, $0) })
        units.sort { (order[$0.id] ?? 0) < (order[$1.id] ?? 0) }
        return TrackCatalog(track: spec.track, groups: allGroups, units: units)
    }

    /// "Lesson 01 — Variables" → ("Lesson 01", "Variables"); "7. Functions" → ("§7", "Functions").
    static func splitTitle(_ text: String, isGroup: Bool) -> (label: String, title: String) {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        if let dash = trimmed.range(of: " — ") {
            return (String(trimmed[..<dash.lowerBound]), String(trimmed[dash.upperBound...]))
        }
        if let match = trimmed.firstMatch(of: /^(\d+)\.\s+(.+)$/) {
            return ("§" + match.1, String(match.2))
        }
        return isGroup ? (trimmed, "") : ("", trimmed)
    }

    /// `<a id="lesson-01"></a>` directly above a heading gives the unit a stable id.
    static func explicitAnchor(before blockIndex: Int, in blocks: [MarkdownBlock]) -> String? {
        var index = blockIndex - 1
        while index >= 0, case .html(let html) = blocks[index] {
            if let match = html.firstMatch(of: /<a\s+(?:id|name)\s*=\s*"([^"]+)"/) { return String(match.1) }
            index -= 1
        }
        return nil
    }

    /// Group subtitles from a contents list: `- [Phase I](#phase-i) · Ownership and borrowing`.
    static func contentsSubtitles(_ source: String) -> [String: String] {
        var result: [String: String] = [:]
        for line in source.split(separator: "\n", omittingEmptySubsequences: true) where line.hasPrefix("- [") {
            if let match = line.firstMatch(of: /^- \[([^\]]+)\]\(#[^)]*\)\s*·\s*(.+)$/) {
                result[String(match.1)] = String(match.2).trimmingCharacters(in: .whitespaces)
            }
        }
        return result
    }

    static func wordCount(_ text: String) -> Int {
        var count = 0
        var inWord = false
        for scalar in text.unicodeScalars {
            let space = CharacterSet.whitespacesAndNewlines.contains(scalar)
            if space { inWord = false } else if !inWord { inWord = true; count += 1 }
        }
        return count
    }
}
