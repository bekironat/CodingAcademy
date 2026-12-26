import Foundation
import Testing
@testable import StudyCore

@Suite struct NewsTests {
    static let now = ISO8601DateFormatter().date(from: "2026-12-26T12:00:00Z")!

    static func json(_ items: String, subject: String = "rust", format: Int = 1) -> Data {
        Data("""
        {"format": \(format), "subject": "\(subject)", "updated": "2026-12-26T05:17:00Z", "items": [\(items)]}
        """.utf8)
    }

    static func item(_ id: String, _ date: String, kind: String = "post", link: String? = nil) -> String {
        """
        {"id": "\(id)", "title": "Item \(id)", "link": "\(link ?? "https://blog.rust-lang.org/\(id)")",
         "source": "Rust Blog", "kind": "\(kind)", "date": "\(date)", "excerpt": "About \(id)."}
        """
    }

    @Test func decodesSortsAndFilters() throws {
        let data = Self.json([
            Self.item("a", "2026-12-01T10:00:00Z"),
            Self.item("b", "2026-12-20T10:00:00Z", kind: "release"),
            Self.item("old", "2026-08-01T10:00:00Z"),                                   // over 90 days
            Self.item("http", "2026-12-21T10:00:00Z", link: "http://example.com/x"),    // not https
            Self.item("b", "2026-12-20T10:00:00Z", kind: "release"),                    // duplicate
            Self.item("future-kind", "2026-12-22T10:00:00Z", kind: "podcast"),           // unknown kind
        ].joined(separator: ","))
        let feed = try NewsFeed.decode(data, subject: "rust", now: Self.now)
        #expect(feed.items.map(\.id) == ["b", "a"])
        #expect(feed.items[0].kind == .release)
        #expect(feed.items[0].excerpt == "About b.")
    }

    @Test func rejectsOtherFormatsAndSubjects() {
        #expect(throws: NewsFeed.DecodeError.unsupportedFormat(2)) {
            try NewsFeed.decode(Self.json("", format: 2), subject: "rust", now: Self.now)
        }
        #expect(throws: NewsFeed.DecodeError.wrongSubject("swift")) {
            try NewsFeed.decode(Self.json("", subject: "swift"), subject: "rust", now: Self.now)
        }
    }

    @Test func roundTrips() throws {
        let feed = try NewsFeed.decode(Self.json(Self.item("a", "2026-12-01T10:00:00Z")), subject: "rust", now: Self.now)
        #expect(try NewsFeed.decode(feed.encoded(), subject: "rust", now: Self.now) == feed)
    }

    @Test func digestPutsARecentReleaseFirst() throws {
        func item(_ id: String, daysAgo: Double, _ kind: NewsItem.Kind = .post) -> NewsItem {
            NewsItem(id: id, title: id, link: URL(string: "https://x.org/\(id)")!, source: "S", kind: kind,
                     date: Self.now.addingTimeInterval(-daysAgo * 86_400))
        }
        let items = [item("p1", daysAgo: 1), item("p2", daysAgo: 2), item("p3", daysAgo: 3), item("r", daysAgo: 10, .release)]
        #expect(NewsDigest.top(items, count: 3, now: Self.now).map(\.id) == ["r", "p1", "p2"])
        let oldRelease = [item("p1", daysAgo: 1), item("r", daysAgo: 30, .release)]
        #expect(NewsDigest.top(oldRelease, count: 3, now: Self.now).map(\.id) == ["p1", "r"])

        let since = Self.now.addingTimeInterval(-2.5 * 86_400)
        #expect(NewsDigest.unreadCount(items, read: ["p1"], since: since) == 1)
        #expect(NewsDigest.unreadCount(items, read: [], since: nil) == 4)
    }
}
