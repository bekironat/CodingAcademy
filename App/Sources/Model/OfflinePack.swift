import CryptoKit
import Foundation
import Observation

/// Saved copies of the web Markdown documents that lessons link to, for reading offline.
///
/// Nothing is downloaded until you ask in Settings. The files live in Application Support,
/// which the system doesn't purge (unlike the URL cache), and `RemoteLoader` falls back to them
/// when the network fails.
@MainActor
@Observable
final class OfflinePack {
    static let shared = OfflinePack()

    /// Every referenced document, in lesson order.
    private(set) var urls: [URL] = []
    private(set) var savedCount = 0
    private(set) var savedBytes: Int64 = 0
    /// Set while downloading.
    private(set) var progress: (done: Int, total: Int)?
    /// Documents the last download couldn't fetch.
    private(set) var failed: [URL] = []

    private var task: Task<Void, Never>?

    var isDownloading: Bool { progress != nil }
    var isComplete: Bool { !urls.isEmpty && savedCount == urls.count }

    func configure(urls: [URL]) {
        var seen: Set<URL> = []
        self.urls = urls.filter { seen.insert($0).inserted }
        refreshStatus()
    }

    func download() {
        guard task == nil else { return }
        let urls = urls
        failed = []
        progress = (0, urls.count)
        task = Task {
            var failures: [URL] = []
            await withTaskGroup(of: (URL, Bool).self) { group in
                var pending = urls.makeIterator()
                // A few at a time, to be gentle with the servers.
                for _ in 0..<4 {
                    if let url = pending.next() { group.addTask { (url, await Self.fetch(url)) } }
                }
                for await (url, saved) in group {
                    if !saved { failures.append(url) }
                    if let progress { self.progress = (progress.done + 1, progress.total) }
                    if Task.isCancelled { group.cancelAll(); continue }
                    if let url = pending.next() { group.addTask { (url, await Self.fetch(url)) } }
                }
            }
            failed = Task.isCancelled ? [] : failures
            progress = nil
            task = nil
            refreshStatus()
        }
    }

    func cancel() {
        task?.cancel()
    }

    func removeAll() {
        cancel()
        try? FileManager.default.removeItem(at: Self.directory)
        failed = []
        refreshStatus()
    }

    private func refreshStatus() {
        var count = 0
        var bytes: Int64 = 0
        for url in urls {
            if let size = try? Self.file(for: url).resourceValues(forKeys: [.fileSizeKey]).fileSize {
                count += 1
                bytes += Int64(size)
            }
        }
        savedCount = count
        savedBytes = bytes
    }

    // MARK: Files

    nonisolated static var directory: URL {
        URL.applicationSupportDirectory.appending(path: "OfflineReferences", directoryHint: .isDirectory)
    }

    nonisolated static func file(for url: URL) -> URL {
        let digest = SHA256.hash(data: Data(url.absoluteString.utf8))
        let name = digest.map { String(format: "%02x", $0) }.joined()
        return directory.appending(path: name + ".md")
    }

    /// The saved copy of a document, if there is one.
    nonisolated static func savedText(for url: URL) -> String? {
        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        components?.fragment = nil
        guard let clean = components?.url, let data = try? Data(contentsOf: file(for: clean)) else { return nil }
        return String(decoding: data, as: UTF8.self)
    }

    /// Downloads one document and saves it. Returns whether it was saved.
    private nonisolated static func fetch(_ url: URL) async -> Bool {
        guard !Task.isCancelled, let text = try? await RemoteLoader.text(at: url, reload: true, useOfflineCopy: false) else {
            return false
        }
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            var target = file(for: url)
            try Data(text.utf8).write(to: target, options: .atomic)
            // Re-downloadable, so keep it out of device backups.
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try? target.setResourceValues(values)
            return true
        } catch {
            return false
        }
    }
}
