import Foundation

/// DocC cross-references such as `<doc:Functions>` and `<doc:Closures#Capturing-Values>`,
/// as used by The Swift Programming Language. Written as autolinks, they would display as
/// `doc:Functions`; `rewrite` turns them into ordinary links with readable text.
public enum DocCLinks {
    /// The target of each `<doc:…>` autolink outside code, without the `doc:` prefix, in order of
    /// first appearance: `"Functions"`, `"Closures#Capturing-Values"`.
    public static func references(in text: String) -> [String] {
        var seen = Set<String>()
        var result: [String] = []
        _ = transformProse(text) { prose in
            for match in prose.matches(of: pattern) where seen.insert(String(match.1)).inserted {
                result.append(String(match.1))
            }
            return String(prose)
        }
        return result
    }

    /// Replaces each `<doc:Target>` outside code with `[Title](doc:Target)`, using `titles[Target]`
    /// or, if there is none, `fallbackTitle(for:)`.
    public static func rewrite(_ text: String, titles: [String: String]) -> String {
        transformProse(text) { prose in
            String(prose.replacing(pattern) { match in
                let target = String(match.1)
                return "[\(escaped(titles[target] ?? fallbackTitle(for: target)))](doc:\(target))"
            })
        }
    }

    /// A readable title from the target alone: the section name if there is one
    /// (`Capturing-Values` → "Capturing Values"), otherwise the page name with its words split
    /// (`TheBasics` → "The Basics", `ClassesAndStructures` → "Classes and Structures").
    public static func fallbackTitle(for target: String) -> String {
        let parts = target.split(separator: "#", maxSplits: 1)
        if parts.count == 2, !parts[1].isEmpty {
            return parts[1].replacingOccurrences(of: "-", with: " ")
        }
        let name = parts.first.map { String($0.split(separator: "/").last ?? $0) } ?? target
        var words: [String] = []
        var current = ""
        for character in name {
            if character.isUppercase, let last = current.last, last.isLowercase || last.isNumber {
                words.append(current)
                current = ""
            }
            current.append(character)
        }
        if !current.isEmpty { words.append(current) }
        let minor: Set<String> = ["And", "Or", "Of", "The", "In", "To", "A", "An", "For", "On", "With"]
        return words.enumerated()
            .map { index, word in index > 0 && minor.contains(word) ? word.lowercased() : word }
            .joined(separator: " ")
    }

    // MARK: Helpers

    nonisolated(unsafe) private static let pattern = /<doc:([^>\s]+)>/

    private static func escaped(_ title: String) -> String {
        var out = ""
        for character in title {
            if "[]\\".contains(character) { out.append("\\") }
            out.append(character)
        }
        return out
    }

    /// Applies `transform` to the prose of `text`: everything except fenced code blocks and
    /// inline code spans, which are copied unchanged.
    private static func transformProse(_ text: String, _ transform: (Substring) -> String) -> String {
        var fence: Substring?
        var out: [String] = []
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let trimmed = line.drop { $0 == " " }
            if let open = fence {
                if trimmed.hasPrefix(open) { fence = nil }
                out.append(String(line))
                continue
            }
            if trimmed.hasPrefix("```") || trimmed.hasPrefix("~~~") {
                fence = trimmed.prefix(3)
                out.append(String(line))
                continue
            }
            // Between backticks is inline code: even-numbered pieces are prose.
            let pieces = line.split(separator: "`", omittingEmptySubsequences: false)
            out.append(pieces.enumerated()
                .map { index, piece in index.isMultiple(of: 2) ? transform(piece) : String(piece) }
                .joined(separator: "`"))
        }
        return out.joined(separator: "\n")
    }
}
