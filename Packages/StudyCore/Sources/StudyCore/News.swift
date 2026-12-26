import Foundation

// News per subject (docs/content-spec/SPEC.md §13).
//
// A daily GitHub Action reads each subject's official blogs, release pages and a few well-known
// community sites, and publishes one small `news/<id>.json` per subject. The app shows the newest
// items on Today and the full list in News. Items link to the article; nothing is copied.

/// One news item: a post, a release or a community article.
public struct NewsItem: Codable, Sendable, Hashable, Identifiable {
    public enum Kind: String, Codable, Sendable, Hashable, CaseIterable {
        /// A new version of the language or its tools.
        case release
        /// A post on an official blog or forum.
        case post
        /// A well-known community site or newsletter.
        case community
    }

    /// Stable across runs: a hash of the link.
    public var id: String
    public var title: String
    public var link: URL
    /// The source's name, such as "Rust Blog".
    public var source: String
    public var kind: Kind
    public var date: Date
    /// Plain text, at most 300 characters.
    public var excerpt: String

    public init(id: String, title: String, link: URL, source: String, kind: Kind, date: Date, excerpt: String = "") {
        self.id = id
        self.title = title
        self.link = link
        self.source = source
        self.kind = kind
        self.date = date
        self.excerpt = excerpt
    }
}

/// A subject's news file.
public struct NewsFeed: Codable, Sendable, Hashable {
    public static let supportedFormat = 1
    /// Items older than this drop off, even if the file still has them.
    public static let maxAge: TimeInterval = 90 * 24 * 60 * 60

    public var format: Int
    public var subject: String
    public var updated: Date
    public var items: [NewsItem]

    public init(subject: String, updated: Date, items: [NewsItem]) {
        self.format = Self.supportedFormat
        self.subject = subject
        self.updated = updated
        self.items = items
    }

    private enum CodingKeys: String, CodingKey { case format, subject, updated, items }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        format = try c.decode(Int.self, forKey: .format)
        subject = try c.decode(String.self, forKey: .subject)
        updated = try c.decode(Date.self, forKey: .updated)
        // One malformed item (an unknown kind from a newer collector, a bad link) is skipped
        // rather than losing the whole feed.
        items = (try c.decode([Lossy<NewsItem>].self, forKey: .items)).compactMap(\.value)
    }

    public enum DecodeError: Error, Equatable {
        case unsupportedFormat(Int)
        case wrongSubject(String)
    }

    /// Reads a news file. Keeps only https links, drops duplicates and old items, newest first.
    public static func decode(_ data: Data, subject: String, now: Date = .now) throws -> NewsFeed {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        var feed = try decoder.decode(NewsFeed.self, from: data)
        guard feed.format == supportedFormat else { throw DecodeError.unsupportedFormat(feed.format) }
        guard feed.subject == subject else { throw DecodeError.wrongSubject(feed.subject) }
        var seen = Set<String>()
        feed.items = feed.items
            .filter { $0.link.scheme == "https" && now.timeIntervalSince($0.date) < maxAge && !$0.title.isEmpty }
            .sorted { $0.date > $1.date }
            .filter { seen.insert($0.id).inserted }
        return feed
    }

    public func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(self)
    }
}

private struct Lossy<Value: Decodable>: Decodable {
    var value: Value?
    init(from decoder: Decoder) throws {
        value = try? Value(from: decoder)
    }
}

/// What the Today card shows: the newest items, with a recent release first so it isn't missed.
public enum NewsDigest {
    /// A release this recent goes to the top of the card.
    public static let releaseWindow: TimeInterval = 14 * 24 * 60 * 60

    public static func top(_ items: [NewsItem], count: Int, now: Date = .now) -> [NewsItem] {
        let sorted = items.sorted { $0.date > $1.date }
        guard let release = sorted.first(where: { $0.kind == .release && now.timeIntervalSince($0.date) < releaseWindow }) else {
            return Array(sorted.prefix(count))
        }
        return Array(([release] + sorted.filter { $0.id != release.id }).prefix(count))
    }

    /// Items newer than the last time you opened the news, that you haven't opened.
    public static func unreadCount(_ items: [NewsItem], read: Set<String>, since: Date?) -> Int {
        items.filter { item in !read.contains(item.id) && (since.map { item.date > $0 } ?? true) }.count
    }
}
