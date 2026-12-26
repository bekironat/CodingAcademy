import Foundation
import Observation
import StudyCore

/// Each subject's news, from the `news` GitHub Release the daily "Collect news" workflow updates.
/// Feeds are cached on the device, so the last news shows offline, and checked at most every few
/// hours. Which items you've opened stays on this device.
@MainActor @Observable
final class NewsStore {
    static let shared = NewsStore()

    static let baseURL = URL(string: "https://github.com/bekironat/CodingAcademy/releases/download/news/")!
    /// How long a fetched feed counts as fresh.
    static let refreshInterval: TimeInterval = 4 * 60 * 60

    /// Subject ID → its feed. A subject without news has no entry.
    private(set) var feeds: [String: NewsFeed] = [:]
    private(set) var loading: Set<String> = []
    private(set) var failed: Set<String> = []
    private(set) var read: Set<String> = Set(UserDefaults.standard.stringArray(forKey: "news.read") ?? []) {
        didSet { UserDefaults.standard.set(Array(read.suffix(2_000)), forKey: "news.read") }
    }
    /// When you last opened the full news list, per subject: items before it don't count as new.
    private var lastSeen: [String: Date] = (UserDefaults.standard.dictionary(forKey: "news.lastSeen") as? [String: Date]) ?? [:] {
        didSet { UserDefaults.standard.set(lastSeen, forKey: "news.lastSeen") }
    }
    private var fetched: [String: Date] = [:]

    private init() {}

    func items(for subject: String) -> [NewsItem] { feeds[subject]?.items ?? [] }

    func isRead(_ item: NewsItem) -> Bool { read.contains(item.id) }

    func unreadCount(for subject: String) -> Int {
        NewsDigest.unreadCount(items(for: subject), read: read, since: lastSeen[subject])
    }

    func markRead(_ item: NewsItem) { read.insert(item.id) }

    func markAllSeen(_ subject: String) { lastSeen[subject] = .now }

    /// Loads the cached feed at once, then fetches a fresh one if the cache is old or `force` is set.
    func refresh(_ subject: String, force: Bool = false) async {
        if feeds[subject] == nil, let cached = Self.cached(subject) { feeds[subject] = cached }
        if !force, let last = fetched[subject], Date.now.timeIntervalSince(last) < Self.refreshInterval { return }
        guard !loading.contains(subject) else { return }
        loading.insert(subject)
        defer { loading.remove(subject) }
        do {
            var request = URLRequest(url: Self.baseURL.appendingPathComponent(subject + ".json"))
            request.cachePolicy = .reloadRevalidatingCacheData
            request.timeoutInterval = 20
            let (data, response) = try await URLSession.shared.data(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            fetched[subject] = .now
            if status == 404 {          // no news for this subject yet
                failed.remove(subject)
                return
            }
            guard status == 200 else { throw URLError(.badServerResponse) }
            let feed = try NewsFeed.decode(data, subject: subject)
            feeds[subject] = feed
            failed.remove(subject)
            try? Self.store(data, subject)
        } catch {
            failed.insert(subject)
        }
    }

    func refresh(_ subjects: [String], force: Bool = false) async {
        await withTaskGroup(of: Void.self) { group in
            for subject in subjects {
                group.addTask { await self.refresh(subject, force: force) }
            }
        }
    }

    // MARK: Cache

    private static func cacheURL(_ subject: String) -> URL? {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?
            .appendingPathComponent("News", isDirectory: true)
            .appendingPathComponent(subject + ".json")
    }

    private static func cached(_ subject: String) -> NewsFeed? {
        guard let url = cacheURL(subject), let data = try? Data(contentsOf: url) else { return nil }
        return try? NewsFeed.decode(data, subject: subject)
    }

    private static func store(_ data: Data, _ subject: String) throws {
        guard let url = cacheURL(subject) else { return }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
    }
}
