import Foundation
import MarkdownCore

// Mock interview feedback, graded on the device (docs/content-spec/SPEC.md §7.7).
//
// Each interview answer can have a short rubric of key points in `interview-keypoints.md`. When
// you answer a question by typing or speaking, `AnswerGrader` checks which key points your answer
// covers and suggests a grade. Nothing leaves the device.

/// One thing a good answer says.
public struct KeyPoint: Sendable, Hashable, Codable {
    public enum Weight: String, Sendable, Hashable, Codable {
        /// A good answer must say this.
        case must
        /// Worth credit, not required.
        case bonus
    }

    public var weight: Weight
    /// The point as shown to the reader: "Every value has exactly one owner".
    public var text: String
    /// Short phrases that count as making the point: "one owner", "single owner".
    public var phrases: [String]

    public init(weight: Weight, text: String, phrases: [String]) {
        self.weight = weight
        self.text = text
        self.phrases = phrases
    }
}

/// `interview-keypoints.md`: key points per interview question.
///
/// ```markdown
/// # Rust Interview Guide — Key points
///
/// ## 1. Ownership and moves                     ← the `###` section of interview.md
///
/// ### What is ownership in Rust, and what problem does it solve?   ← the `####` question
///
/// - must: Every value has one owner and is dropped when the owner goes out of scope | one owner; single owner; dropped
/// - bonus: Works for files and locks through Drop (RAII) | drop; raii
/// ```
///
/// Questions are matched by their text (as slugs), within the section when the same question text
/// appears in more than one section.
public enum KeyPointSet {
    public struct Entry: Sendable, Equatable {
        public var section: String
        public var question: String
        public var points: [KeyPoint]
    }

    /// Reads the file into entries, in file order. Lines that aren't points are ignored.
    public static func entries(_ source: String) -> [Entry] {
        var entries: [Entry] = []
        var section = ""
        var current: Entry?
        var inFence = false
        for raw in source.components(separatedBy: .newlines) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("```") || line.hasPrefix("~~~") { inFence.toggle(); continue }
            if inFence { continue }
            if line.hasPrefix("### ") {
                if let current { entries.append(current) }
                current = Entry(section: section, question: String(line.dropFirst(4)).trimmingCharacters(in: .whitespaces),
                                points: [])
            } else if line.hasPrefix("## ") {
                if let done = current { entries.append(done); current = nil }
                section = String(line.dropFirst(3)).trimmingCharacters(in: .whitespaces)
            } else if line.hasPrefix("- ") || line.hasPrefix("* "), let point = parsePoint(String(line.dropFirst(2))) {
                current?.points.append(point)
            }
        }
        if let current { entries.append(current) }
        return entries.filter { !$0.points.isEmpty }
    }

    /// `must: The point | phrase one; phrase two`.
    static func parsePoint(_ text: String) -> KeyPoint? {
        let lower = text.lowercased()
        let weight: KeyPoint.Weight
        let rest: Substring
        if lower.hasPrefix("must:") {
            weight = .must
            rest = text.dropFirst(5)
        } else if lower.hasPrefix("bonus:") {
            weight = .bonus
            rest = text.dropFirst(6)
        } else {
            return nil
        }
        let parts = rest.split(separator: "|", maxSplits: 1, omittingEmptySubsequences: false)
        let shown = parts[0].trimmingCharacters(in: .whitespaces)
        guard !shown.isEmpty else { return nil }
        let phrases = parts.count > 1
            ? parts[1].split(separator: ";").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            : []
        return KeyPoint(weight: weight, text: shown, phrases: phrases)
    }

    /// Matches the file against the interview questions of one track. Returns question ID → key
    /// points, and the entries that match no question (for tests and the content tool).
    public static func build(_ source: String, questions: [InterviewQuestion], units: [StudyUnit])
        -> (points: [String: [KeyPoint]], unmatched: [String]) {
        let titles = Dictionary(units.map { ($0.id, Slugger.baseSlug($0.title)) }, uniquingKeysWith: { a, _ in a })
        var bySlug: [String: [InterviewQuestion]] = [:]
        for question in questions {
            bySlug[Slugger.baseSlug(question.promptText), default: []].append(question)
        }
        var result: [String: [KeyPoint]] = [:]
        var unmatched: [String] = []
        for entry in entries(source) {
            var candidates = bySlug[Slugger.baseSlug(stripMarkdown(entry.question))] ?? []
            if candidates.count > 1 {
                let section = Slugger.baseSlug(stripLabel(entry.section))
                candidates = candidates.filter { titles[$0.unitID] == section }
            }
            guard candidates.count == 1 else {
                unmatched.append("\(entry.section) › \(entry.question)")
                continue
            }
            result[candidates[0].id] = entry.points
        }
        return (result, unmatched)
    }

    /// "1. Ownership and moves" → "Ownership and moves".
    static func stripLabel(_ title: String) -> String {
        guard let dot = title.firstIndex(of: "."), title[..<dot].allSatisfy(\.isNumber), !title[..<dot].isEmpty else {
            return title
        }
        return title[title.index(after: dot)...].trimmingCharacters(in: .whitespaces)
    }

    /// The question as plain text: inline code and emphasis markers removed.
    static func stripMarkdown(_ text: String) -> String {
        MarkdownParser.parse(text).blocks.first.map { block -> String in
            if case .paragraph(let inlines) = block { return inlines.plainText }
            return text
        } ?? text
    }
}

/// How well an answer covers one key point.
public enum Coverage: String, Sendable, Hashable, Codable {
    case covered, partly, missed
}

/// The result of grading one answer.
public struct AnswerFeedback: Sendable, Hashable {
    public struct PointResult: Sendable, Hashable {
        public var point: KeyPoint
        public var coverage: Coverage
        /// The phrase or answer sentence that matched, for highlighting.
        public var evidence: String?
    }

    public var points: [PointResult]
    public var suggested: RecallGrade
    /// One line on why: "You covered 2 of 3 key points."
    public var reason: String
    public var wordCount: Int

    public var missed: [KeyPoint] { points.filter { $0.coverage != .covered }.map(\.point) }
}

/// Grades a typed or spoken answer against key points, on the device.
///
/// Each key point counts as covered when one of its phrases appears in the answer (in any word
/// form, allowing small typos and speech-recognition errors), or when a sentence of the answer is
/// close in meaning to the point (`similarity`, optional, from the app's sentence embeddings).
public struct AnswerGrader: Sendable {
    /// Meaning similarity of two sentences, 0…1. The app passes Apple's sentence embeddings;
    /// tests and devices without them leave it out.
    public var similarity: (@Sendable (String, String) -> Double?)?
    /// Similarity at which a point counts as covered, and as partly covered.
    public var coveredThreshold = 0.86
    public var partlyThreshold = 0.78

    public init(similarity: (@Sendable (String, String) -> Double?)? = nil) {
        self.similarity = similarity
    }

    public func grade(_ answer: String, points: [KeyPoint]) -> AnswerFeedback {
        let tokens = Self.tokens(answer)
        let sentences = Self.sentences(answer)
        let results = points.map { point -> AnswerFeedback.PointResult in
            evaluate(point, tokens: tokens, sentences: sentences)
        }
        let musts = results.filter { $0.point.weight == .must }
        let score = musts.reduce(0.0) { sum, result in
            sum + (result.coverage == .covered ? 1 : result.coverage == .partly ? 0.5 : 0)
        }
        let grade: RecallGrade
        if tokens.count < 3 {
            grade = .missed
        } else if musts.isEmpty {
            grade = results.contains { $0.coverage == .covered } ? .got : .partly
        } else if score >= Double(musts.count) {
            grade = .got
        } else if score >= Double(musts.count) / 2 {
            grade = .partly
        } else {
            grade = .missed
        }
        let coveredMusts = musts.filter { $0.coverage == .covered }.count
        let bonus = results.filter { $0.point.weight == .bonus && $0.coverage == .covered }.count
        var reason = musts.isEmpty
            ? "You covered \(results.filter { $0.coverage == .covered }.count) of \(results.count) points."
            : "You covered \(coveredMusts) of \(musts.count) key points"
        if !musts.isEmpty {
            reason += bonus > 0 ? ", plus \(bonus) extra." : "."
        }
        if tokens.count < 3 { reason = "Your answer is too short to grade." }
        return AnswerFeedback(points: results, suggested: grade, reason: reason, wordCount: Self.wordCount(answer))
    }

    private func evaluate(_ point: KeyPoint, tokens: [String], sentences: [String]) -> AnswerFeedback.PointResult {
        for phrase in point.phrases {
            let wanted = Self.tokens(phrase)
            if !wanted.isEmpty, Self.contains(tokens, phrase: wanted) {
                return .init(point: point, coverage: .covered, evidence: phrase)
            }
        }
        var best: (score: Double, sentence: String)?
        if let similarity {
            for sentence in sentences {
                if let score = similarity(sentence, point.text), score > (best?.score ?? 0) {
                    best = (score, sentence)
                }
            }
        }
        if let best, best.score >= coveredThreshold {
            return .init(point: point, coverage: .covered, evidence: best.sentence)
        }
        // Most of the point's own content words, or a near miss in meaning.
        let content = Self.tokens(point.text).filter { !Self.stopWords.contains($0) }
        let found = content.filter { word in tokens.contains { Self.matches($0, word) } }
        let share = content.isEmpty ? 0 : Double(found.count) / Double(content.count)
        if share >= 0.75 { return .init(point: point, coverage: .covered, evidence: nil) }
        if share >= 0.5 || (best?.score ?? 0) >= partlyThreshold {
            return .init(point: point, coverage: .partly, evidence: best?.sentence)
        }
        // Any phrase half-present counts as partly.
        for phrase in point.phrases {
            let wanted = Self.tokens(phrase)
            if wanted.count >= 2, wanted.filter({ w in tokens.contains { Self.matches($0, w) } }).count * 2 >= wanted.count {
                return .init(point: point, coverage: .partly, evidence: phrase)
            }
        }
        return .init(point: point, coverage: .missed, evidence: nil)
    }

    // MARK: Text

    /// Lower-cased word stems. Code is split into words (`Box<dyn Trait>` → box, dyn, trait) and
    /// spoken symbols are mapped (`ampersand` → `&`).
    static func tokens(_ text: String) -> [String] {
        let folded = text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
        var words: [String] = []
        var current = ""
        func flush() {
            if !current.isEmpty { words.append(current); current = "" }
        }
        for scalar in folded.unicodeScalars {
            if CharacterSet.alphanumerics.contains(scalar) {
                current.unicodeScalars.append(scalar)
            } else if scalar == "&" {
                flush()
                words.append("&")
            } else if scalar == "'" {
                continue  // don't → dont
            } else {
                flush()
            }
        }
        flush()
        return words.map { spoken[$0] ?? $0 }.map(stem)
    }

    static func wordCount(_ text: String) -> Int {
        text.split { $0.isWhitespace || $0.isNewline }.count
    }

    static func sentences(_ text: String) -> [String] {
        var result: [String] = []
        text.enumerateSubstrings(in: text.startIndex..., options: .bySentences) { sentence, _, _, _ in
            if let sentence = sentence?.trimmingCharacters(in: .whitespacesAndNewlines), !sentence.isEmpty {
                result.append(sentence)
            }
        }
        return result.isEmpty && !text.isEmpty ? [text] : result
    }

    /// Whether `phrase` appears in `tokens` with its words in order, allowing a few words between them.
    static func contains(_ tokens: [String], phrase: [String]) -> Bool {
        guard let first = phrase.first else { return false }
        let slack = 3
        for start in tokens.indices where matches(tokens[start], first) {
            var position = start
            var ok = true
            for word in phrase.dropFirst() {
                let window = (position + 1)..<min(tokens.count, position + 2 + slack)
                guard let next = window.first(where: { matches(tokens[$0], word) }) else { ok = false; break }
                position = next
            }
            if ok { return true }
        }
        return false
    }

    /// Same stem, or a small typo in a long word.
    static func matches(_ a: String, _ b: String) -> Bool {
        if a == b { return true }
        let longest = max(a.count, b.count)
        guard longest >= 5, abs(a.count - b.count) <= 2 else { return false }
        return editDistance(a, b, limit: longest >= 8 ? 2 : 1) != nil
    }

    /// Levenshtein distance if it is at most `limit`.
    static func editDistance(_ a: String, _ b: String, limit: Int) -> Int? {
        let a = Array(a), b = Array(b)
        var previous = Array(0...b.count)
        for i in 1...max(a.count, 1) where !a.isEmpty {
            var row = [i] + Array(repeating: 0, count: b.count)
            var rowMin = row[0]
            for j in 1...max(b.count, 1) where !b.isEmpty {
                let cost = a[i - 1] == b[j - 1] ? 0 : 1
                row[j] = min(previous[j] + 1, row[j - 1] + 1, previous[j - 1] + cost)
                rowMin = min(rowMin, row[j])
            }
            if rowMin > limit { return nil }
            previous = row
        }
        let distance = previous[b.count]
        return distance <= limit ? distance : nil
    }

    /// A light English stemmer: enough that "moves", "moved" and "moving" all read as "mov".
    static func stem(_ word: String) -> String {
        guard word.count > 3, word.allSatisfy(\.isLetter) else { return word }
        for suffix in ["ations", "ation", "ings", "ing", "edly", "ies", "ied", "es", "ed", "ly", "s", "e"] {
            if word.hasSuffix(suffix), word.count - suffix.count >= 3 {
                var base = String(word.dropLast(suffix.count))
                if suffix == "ies" || suffix == "ied" { base += "y" }
                // "dropped" → "dropp" → "drop"
                if let last = base.last, base.count >= 4, base.dropLast().last == last, !"aeiou".contains(last) {
                    base.removeLast()
                }
                return base
            }
        }
        return word
    }

    /// Words a speech recognizer writes out instead of the symbol.
    static let spoken: [String: String] = ["ampersand": "&", "mutable": "mut"]

    static let stopWords: Set<String> = [
        "a", "an", "the", "and", "or", "of", "to", "in", "on", "for", "is", "are", "be", "it", "its", "that",
        "this", "with", "as", "by", "at", "from", "you", "your", "can", "not", "but", "so", "when", "which",
        "what", "how", "has", "have", "do", "does", "than", "then", "there", "their", "they", "into", "one",
    ].reduce(into: Set<String>()) { $0.insert(stem($1)) }
}

/// Speaking statistics for a spoken answer.
public struct SpeechStats: Sendable, Hashable {
    public var words: Int
    public var seconds: Double
    public var fillers: Int

    public init(transcript: String, seconds: Double) {
        let words = transcript.lowercased().split { !$0.isLetter && $0 != "'" }
        self.words = words.count
        self.seconds = seconds
        self.fillers = words.filter { Self.fillerWords.contains(String($0)) }.count
    }

    /// Words per minute, or nil for very short answers.
    public var wordsPerMinute: Int? {
        seconds >= 5 ? Int((Double(words) / seconds * 60).rounded()) : nil
    }

    static let fillerWords: Set<String> = ["um", "uh", "erm", "er", "hmm", "uhm", "umm"]
}
