import Foundation
import Observation
import StudyCore

/// Where downloaded content packs live, and which one each subject uses.
///
/// Each pack is unpacked into `Application Support/ContentPacks/<id>/<version>/` (the package's
/// files plus `entry.json`, its manifest entry). `state.json` records the active and previous
/// version per subject. A pack is only used while it is newer than the content bundled in the app,
/// so installing a newer app build never goes back to older downloaded content.
enum ContentPackStorage {
    struct State: Codable, Sendable {
        var active: [String: String] = [:]
        var previous: [String: String] = [:]
    }

    static var root: URL {
        URL.applicationSupportDirectory.appending(path: "ContentPacks", directoryHint: .isDirectory)
    }

    private static var stateFile: URL { root.appending(path: "state.json") }

    static func directory(_ id: String, _ version: String) -> URL {
        root.appending(path: id, directoryHint: .isDirectory).appending(path: version, directoryHint: .isDirectory)
    }

    static func loadState() -> State {
        guard let data = try? Data(contentsOf: stateFile),
              let state = try? JSONDecoder().decode(State.self, from: data) else { return State() }
        return state
    }

    static func save(_ state: State) throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try JSONEncoder().encode(state).write(to: stateFile, options: .atomic)
    }

    /// The content version bundled in the app, from `Content/<id>/subject.json`.
    static func bundledVersion(_ id: String) -> ContentVersion? {
        struct Subject: Decodable {
            struct Content: Decodable { var version: String }
            var content: Content
        }
        guard let url = Bundle.main.resourceURL?.appending(path: "Content/\(id)/subject.json"),
              let data = try? Data(contentsOf: url),
              let subject = try? JSONDecoder().decode(Subject.self, from: data) else { return nil }
        return ContentVersion(subject.content.version)
    }

    /// Subject ID → the folder and manifest entry of the pack to read instead of the bundled files.
    static func activePacks() -> [String: (directory: URL, version: ContentVersion, entry: LanguageInfo)] {
        var result: [String: (URL, ContentVersion, LanguageInfo)] = [:]
        for (id, text) in loadState().active {
            guard let version = ContentVersion(text) else { continue }
            if let bundled = bundledVersion(id), bundled >= version { continue }
            let folder = directory(id, text)
            guard let data = try? Data(contentsOf: folder.appending(path: "entry.json")),
                  let entry = try? JSONDecoder().decode(LanguageInfo.self, from: data), entry.id == id else { continue }
            result[id] = (folder, version, entry)
        }
        return result
    }

    /// Writes a checked pack to disk and makes it the subject's active version. Keeps the version it
    /// replaces for Revert and removes older ones.
    static func install(_ pack: ContentPack) throws {
        let fm = FileManager.default
        let target = directory(pack.id, pack.version)
        let staging = root.appending(path: ".staging-\(UUID().uuidString)", directoryHint: .isDirectory)
        try fm.createDirectory(at: staging, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: staging) }
        for (name, text) in pack.files {
            // Plain file names only: nothing in a pack may write outside its folder.
            guard !name.isEmpty, !name.hasPrefix("."), !name.contains("/"), !name.contains("\\") else { continue }
            try Data(text.utf8).write(to: staging.appending(path: name))
        }
        try JSONEncoder().encode(pack.entry).write(to: staging.appending(path: "entry.json"))
        try fm.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
        if fm.fileExists(atPath: target.path) { try fm.removeItem(at: target) }
        try fm.moveItem(at: staging, to: target)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true  // downloadable again
        var subjectFolder = target.deletingLastPathComponent()
        try? subjectFolder.setResourceValues(values)

        var state = loadState()
        if let current = state.active[pack.id], current != pack.version {
            state.previous[pack.id] = current
        } else if state.active[pack.id] == nil {
            state.previous[pack.id] = nil  // revert goes back to the bundled content
        }
        state.active[pack.id] = pack.version
        try save(state)
        prune(pack.id, keeping: [state.active[pack.id], state.previous[pack.id]].compactMap { $0 })
    }

    /// Goes back to the previous pack, or to the bundled content when there is none.
    static func revert(_ id: String) throws {
        var state = loadState()
        state.active[id] = state.previous[id]
        state.previous[id] = nil
        try save(state)
        prune(id, keeping: [state.active[id]].compactMap { $0 })
    }

    private static func prune(_ id: String, keeping versions: [String]) {
        let folder = root.appending(path: id, directoryHint: .isDirectory)
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        for name in names where !versions.contains(name) {
            try? FileManager.default.removeItem(at: folder.appending(path: name))
        }
    }
}

/// Checks GitHub for newer content and installs it (docs/content-spec/SPEC.md §12).
///
/// The catalog is checked at most once a day, plus whenever you ask in Settings. With automatic
/// updates on, PATCH and MINOR updates download on Wi-Fi in the background and apply the next time
/// the app opens; MAJOR updates, which can move lessons, always wait for you.
@MainActor
@Observable
final class ContentUpdater {
    static let shared = ContentUpdater()

    /// The newest published catalog. Always the latest GitHub Release of the repository.
    static let catalogURL = URL(string: "https://github.com/bekironat/CodingAcademy/releases/latest/download/catalog.json")!
    /// Ed25519 public key of the publish workflow (its private half is the CONTENT_SIGNING_KEY secret).
    static let publicKey = "gHirJm7dXydf30JcNRIpMOMv0JCmglIDT10d39WryTc="

    struct SubjectStatus: Identifiable {
        var id: String
        var name: String
        /// What the app is showing now.
        var running: ContentVersion?
        /// What will show after the next launch, when an update was installed in the background.
        var installed: ContentVersion?
        var bundled: ContentVersion?
        var available: ContentCatalog.Entry?
        var canRevert: Bool

        var current: ContentVersion? { installed ?? running }

        var update: ContentUpdateKind? {
            guard let current, let entry = available, entry.isSupported, let next = entry.contentVersion else { return nil }
            return current.update(to: next)
        }

        var appliesOnNextLaunch: Bool {
            guard let installed, let running else { return false }
            return installed != running
        }
    }

    private(set) var catalog: ContentCatalog?
    private(set) var isChecking = false
    private(set) var installing: Set<String> = []
    private(set) var errorMessage: String?
    private(set) var lastChecked: Date? = UserDefaults.standard.object(forKey: "content.lastChecked") as? Date {
        didSet { UserDefaults.standard.set(lastChecked, forKey: "content.lastChecked") }
    }
    var autoUpdate = UserDefaults.standard.object(forKey: "content.autoUpdate") as? Bool ?? true {
        didSet { UserDefaults.standard.set(autoUpdate, forKey: "content.autoUpdate") }
    }
    /// Subject ID → the content version the app loaded at launch or last reload.
    private(set) var running: [String: ContentVersion] = [:]
    private var state = ContentPackStorage.loadState()

    /// Reloads the app's content after an update you started, so it shows at once.
    var reloadContent: (@MainActor () async -> Void)?

    func didLoad(_ versions: [String: ContentVersion]) {
        running = versions
        state = ContentPackStorage.loadState()
    }

    func statuses(for manifest: ContentManifest) -> [SubjectStatus] {
        manifest.languages.map { language in
            let bundled = ContentPackStorage.bundledVersion(language.id)
            var installed = state.active[language.id].flatMap(ContentVersion.init)
            if let pack = installed, let bundled, bundled >= pack { installed = nil }
            return SubjectStatus(id: language.id, name: language.name, running: running[language.id] ?? bundled,
                                 installed: installed, bundled: bundled, available: catalog?.entry(language.id),
                                 canRevert: installed != nil)
        }
    }

    /// Checks if the last check was more than a day ago; installs small updates when allowed.
    func checkIfDue(manifest: ContentManifest) async {
        if let lastChecked, Date.now.timeIntervalSince(lastChecked) < 24 * 60 * 60 { return }
        await check(manifest: manifest, userInitiated: false)
    }

    func check(manifest: ContentManifest, userInitiated: Bool) async {
        guard !isChecking else { return }
        isChecking = true
        defer { isChecking = false }
        do {
            let session = Self.session(expensiveAllowed: userInitiated)
            async let catalogData = Self.fetch(Self.catalogURL, session: session)
            async let signatureData = Self.fetch(Self.catalogURL.appendingPathExtension("sig"), session: session)
            let signature = String(decoding: try await signatureData, as: UTF8.self)
            let fetched = try ContentCatalog.verified(try await catalogData, signature: signature, publicKey: Self.publicKey)
            if let catalog, fetched.catalogVersion < catalog.catalogVersion { return }  // a stale copy
            catalog = fetched
            lastChecked = .now
            errorMessage = nil
        } catch {
            if userInitiated { errorMessage = Self.describe(error) }
            return
        }
        guard autoUpdate, !userInitiated else { return }
        for status in statuses(for: manifest) {
            guard let kind = status.update, kind != .major, let entry = status.available else { continue }
            // Background installs apply on the next launch, so nothing changes under you mid-lesson.
            try? await download(entry, expensiveAllowed: false)
        }
    }

    /// Installs one subject's update now and reloads the content.
    func install(_ entry: ContentCatalog.Entry) async {
        do {
            try await download(entry, expensiveAllowed: true)
            errorMessage = nil
            await reloadContent?()
        } catch {
            errorMessage = "\(entry.name): \(Self.describe(error))"
        }
    }

    func revert(_ id: String) async {
        do {
            try ContentPackStorage.revert(id)
            state = ContentPackStorage.loadState()
            await reloadContent?()
        } catch {
            errorMessage = Self.describe(error)
        }
    }

    private func download(_ entry: ContentCatalog.Entry, expensiveAllowed: Bool) async throws {
        guard !installing.contains(entry.id) else { return }
        installing.insert(entry.id)
        defer { installing.remove(entry.id) }
        let data = try await Self.fetch(entry.url, session: Self.session(expensiveAllowed: expensiveAllowed),
                                        maxBytes: max(entry.bytes, 1) + 1)
        try await Task.detached(priority: .utility) {
            let pack = try ContentPack.decode(data, for: entry)
            try ContentPackStorage.install(pack)
        }.value
        state = ContentPackStorage.loadState()
    }

    // MARK: Network

    private static func session(expensiveAllowed: Bool) -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.allowsExpensiveNetworkAccess = expensiveAllowed
        configuration.allowsConstrainedNetworkAccess = expensiveAllowed
        configuration.timeoutIntervalForRequest = 30
        return URLSession(configuration: configuration)
    }

    private static func fetch(_ url: URL, session: URLSession, maxBytes: Int = 1024 * 1024) async throws -> Data {
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
        request.setValue("application/octet-stream, application/json;q=0.9", forHTTPHeaderField: "Accept")
        let (data, response) = try await session.data(for: request)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw URLError(http.statusCode == 404 ? .fileDoesNotExist : .badServerResponse)
        }
        guard data.count <= maxBytes else { throw ContentPackError.corrupt }
        return data
    }

    private static func describe(_ error: any Error) -> String {
        if let error = error as? ContentPackError { return error.localizedDescription }
        if let error = error as? URLError {
            switch error.code {
            case .fileDoesNotExist: return "No content has been published yet."
            case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed: return "You're offline."
            default: return "Couldn't reach GitHub. Try again later."
            }
        }
        return error.localizedDescription
    }
}
