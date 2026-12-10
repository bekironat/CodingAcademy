import MarkdownCore
import MarkdownRendering
import StudyCore
import SwiftUI

/// Where a web link from a document goes.
enum WebLinks {
    /// DocC catalogs such as The Swift Programming Language link between pages with
    /// `doc:Name` or `doc:Name#Section`. Each page is `Name.md` in one of the catalog's folders,
    /// so look next to the current page first, then in the catalog's root and its usual
    /// top-level folders.
    static func docCRoute(_ destination: String, from base: URL) -> RemoteDocumentRoute? {
        guard destination.lowercased().hasPrefix("doc:") else { return nil }
        var target = String(destination.dropFirst(4))
        var fragment: String?
        if let hash = target.firstIndex(of: "#") {
            fragment = String(target[target.index(after: hash)...])
            target = String(target[..<hash])
        }
        // `doc://Bundle/documentation/Book/Name` also ends in the page name.
        guard let name = target.split(separator: "/").last.map(String.init), !name.isEmpty else { return nil }
        let fileName = name + ".md"
        let primary = base.deletingLastPathComponent().appendingPathComponent(fileName)
        var alternatives: [URL] = []
        let absolute = base.absoluteString
        if let catalog = absolute.range(of: ".docc/"), let root = URL(string: String(absolute[..<catalog.upperBound])) {
            alternatives.append(root.appendingPathComponent(fileName))
            for folder in ["LanguageGuide", "ReferenceManual", "GuidedTour"] {
                alternatives.append(root.appendingPathComponent(folder).appendingPathComponent(fileName))
            }
        }
        alternatives.removeAll { $0 == primary }
        return RemoteDocumentRoute(url: primary, fragment: fragment.flatMap { $0.isEmpty ? nil : $0 },
                                   alternatives: alternatives)
    }

    /// Markdown files on the web (raw files, GitHub/GitLab "blob" pages, repository and folder
    /// READMEs) open in the app on top of the current screen. Other web pages open in the
    /// browser. Mail and phone links go to the system. Returns nil for any other kind of link,
    /// which the caller reports instead of opening.
    @MainActor
    static func open(_ url: URL, navigator: UnitNavigator) -> OpenURLAction.Result? {
        switch url.scheme?.lowercased() {
        case "http", "https":
            if let document = RemoteMarkdown.documentURL(for: url) {
                let fragment = url.fragment.flatMap { $0.isEmpty ? nil : $0 }
                navigator.push(RemoteDocumentRoute(url: document, fragment: fragment))
                return .handled
            }
            // A raw file that isn't Markdown opens on its GitHub page rather than as plain text.
            return .systemAction(RemoteMarkdown.browserURL(for: url))
        case "mailto", "tel", "sms", "facetime", "facetime-audio":
            return .systemAction(url)
        default:
            return nil
        }
    }
}

/// Real titles for DocC cross-references (`doc:Functions`, `doc:Closures#Capturing-Values`):
/// the linked page's title, or the linked section's heading. Fetched once and kept for the
/// app's lifetime; the pages themselves also stay in the URL cache.
@MainActor
enum DocCTitles {
    /// Absolute page URL + "#" + section → title.
    private static var cache: [String: String] = [:]

    private static func key(_ route: RemoteDocumentRoute) -> String {
        route.url.absoluteString + "#" + (route.fragment ?? "")
    }

    /// Titles already known for `targets` (as written after `doc:`) in the page at `base`.
    static func known(_ targets: [String], base: URL) -> [String: String] {
        targets.reduce(into: [:]) { titles, target in
            if let route = WebLinks.docCRoute("doc:" + target, from: base), let title = cache[key(route)] {
                titles[target] = title
            }
        }
    }

    /// Looks up the titles that aren't known yet. Links into `current` itself need no download;
    /// other pages are fetched at most four at a time, once each however many sections are linked.
    static func resolve(_ targets: [String], base: URL, current: MarkdownDocument) async {
        var pages: [URL: (route: RemoteDocumentRoute, fragments: [String?])] = [:]
        for target in targets {
            guard let route = WebLinks.docCRoute("doc:" + target, from: base), cache[key(route)] == nil else { continue }
            if route.url == base {
                if let title = title(in: current, fragment: route.fragment) { cache[key(route)] = title }
            } else {
                pages[route.url, default: (route, [])].fragments.append(route.fragment)
            }
        }
        let jobs = Array(pages.values)
        for start in stride(from: 0, to: jobs.count, by: 4) {
            let batch = Array(jobs[start..<min(start + 4, jobs.count)])
            let documents = await withTaskGroup(of: (Int, URL?, MarkdownDocument?).self) { group in
                for (index, job) in batch.enumerated() {
                    let candidates = [job.route.url] + job.route.alternatives
                    group.addTask { await fetch(candidates).map { (index, $0.0, $0.1) } ?? (index, nil, nil) }
                }
                var results: [(Int, URL?, MarkdownDocument?)] = []
                for await result in group { results.append(result) }
                return results
            }
            for (index, _, document) in documents {
                guard let document else { continue }
                let job = batch[index]
                for fragment in job.fragments {
                    var route = job.route
                    route.fragment = fragment
                    if let title = title(in: document, fragment: fragment) { cache[key(route)] = title }
                }
            }
        }
    }

    /// The first of `urls` that downloads, parsed.
    nonisolated private static func fetch(_ urls: [URL]) async -> (URL, MarkdownDocument)? {
        for url in urls {
            if let text = try? await RemoteLoader.text(at: url) { return (url, MarkdownParser.parse(text)) }
        }
        return nil
    }

    /// A section's heading text, or the page's title when there is no section.
    nonisolated static func title(in document: MarkdownDocument, fragment: String?) -> String? {
        guard let fragment else { return document.metadataTitle ?? document.title }
        let decoded = fragment.removingPercentEncoding ?? fragment
        guard let index = document.anchors[decoded] ?? document.anchors[decoded.lowercased()]
                ?? document.anchors[Slugger.baseSlug(decoded)],
              document.blocks.indices.contains(index),
              case .heading(_, let inlines, _) = document.blocks[index] else { return nil }
        let text = inlines.plainText.trimmingCharacters(in: .whitespaces)
        return text.isEmpty ? nil : text
    }
}

/// Reads a Markdown document from the web, such as a Swift Evolution proposal or a chapter of
/// The Swift Programming Language that a lesson links to, with the same renderer as the lessons.
struct RemoteDocumentView: View {
    let route: RemoteDocumentRoute

    @Environment(Preferences.self) private var preferences
    @Environment(\.unitNavigator) private var navigator
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.openURL) private var openURL     // the system's, for the toolbar

    private enum LoadState {
        case loading
        case loaded(MarkdownDocument)
        case failed(String)
    }

    @State private var state = LoadState.loading
    /// The address that loaded: `route.url`, or one of its alternatives.
    @State private var loadedURL: URL?
    @State private var reloads = 0
    @State private var scrollTarget: Int?
    @State private var linkError: String?

    private var documentURL: URL { loadedURL ?? route.url }
    private var browserURL: URL { RemoteMarkdown.browserURL(for: documentURL) }

    var body: some View {
        content
            .navigationTitle(title)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { toolbar }
            .task(id: reloads) { await load() }
            .alert("Can't Open Link", isPresented: Binding(get: { linkError != nil }, set: { if !$0 { linkError = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(linkError ?? "")
            }
    }

    @ViewBuilder
    private var content: some View {
        switch state {
        case .loading:
            ProgressView("Loading \(documentURL.host() ?? "document")…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed(let message):
            ContentUnavailableView {
                Label("Couldn't Open Document", systemImage: "exclamationmark.icloud")
            } description: {
                Text(message)
            } actions: {
                Button("Try Again") { reloads += 1 }
                Button("Open in Browser") { openURL(browserURL) }
            }
        case .loaded(let document):
            reader(document)
        }
    }

    private var title: String {
        if case .loaded(let document) = state, let title = document.metadataTitle ?? document.title, !title.isEmpty {
            return title
        }
        return documentURL.deletingPathExtension().lastPathComponent
    }

    private func reader(_ document: MarkdownDocument) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 14) {
                    source
                    ForEach(Array(document.blocks.enumerated()), id: \.offset) { index, block in
                        BlockView(block: block).id(index)
                    }
                }
                .padding(.horizontal, sizeClass == .compact ? 18 : 32)
                .padding(.vertical, 16)
                .frame(maxWidth: 900)
                .frame(maxWidth: .infinity)
            }
            .onChange(of: scrollTarget) { _, target in
                guard let target else { return }
                withAnimation(.snappy) { proxy.scrollTo(target, anchor: .top) }
                scrollTarget = nil
            }
            .onAppear {
                // Open at the linked section, once the blocks exist.
                if let fragment = route.fragment, let index = blockIndex(forAnchor: fragment, in: document) {
                    DispatchQueue.main.async { proxy.scrollTo(index, anchor: .top) }
                }
            }
        }
        // Relative images and links resolve against the document's own address.
        .environment(\.renderContext, RenderContext(baseURL: documentURL,
                                                    wrapCode: preferences.wrapCode,
                                                    showLineNumbers: preferences.showLineNumbers))
        .environment(\.openURL, OpenURLAction { handleLink($0, in: document) })
        #if os(iOS)
        .dynamicTypeSize(preferences.dynamicTypeSize)
        #endif
    }

    /// Where the document comes from, so it's clear this isn't part of the course.
    private var source: some View {
        Label {
            Text("\(documentURL.host() ?? documentURL.absoluteString) · \(documentURL.lastPathComponent)")
        } icon: {
            Image(systemName: "globe")
        }
        .font(.caption.weight(.medium))
        .foregroundStyle(.secondary)
        .lineLimit(1)
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Menu {
                Button { openURL(browserURL) } label: { Label("Open in Browser", systemImage: "safari") }
                ShareLink(item: browserURL) { Label("Share Link", systemImage: "square.and.arrow.up") }
                Divider()
                Button { reloads += 1 } label: { Label("Reload", systemImage: "arrow.clockwise") }
            } label: {
                Label("Document", systemImage: "ellipsis.circle")
            }
        }
    }

    // MARK: Loading

    private func load() async {
        // Keep showing the current document while reloading; show the spinner only the first time.
        if case .loaded = state {} else { state = .loading }
        do {
            var candidates = [loadedURL ?? route.url] + route.alternatives
            var text: String?
            while text == nil, !candidates.isEmpty {
                let url = candidates.removeFirst()
                do {
                    text = try await RemoteLoader.text(at: url, reload: reloads > 0)
                    loadedURL = url
                } catch let error as RemoteLoader.LoadError where error.statusCode == 404 && !candidates.isEmpty {
                    continue   // not here; try the next place
                }
            }
            guard let text else { return }
            // DocC cross-references show as readable links: known titles at once, a tidied
            // name otherwise. The real titles are then looked up and the page updates.
            let base = loadedURL ?? route.url
            let targets = DocCLinks.references(in: text)
            let document = await Self.parse(DocCLinks.rewrite(text, titles: DocCTitles.known(targets, base: base)))
            state = .loaded(document)
            guard !targets.isEmpty else { return }
            let before = DocCTitles.known(targets, base: base)
            await DocCTitles.resolve(targets, base: base, current: document)
            let titles = DocCTitles.known(targets, base: base)
            guard titles != before, !Task.isCancelled else { return }
            state = .loaded(await Self.parse(DocCLinks.rewrite(text, titles: titles)))
        } catch is CancellationError {
            return
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    nonisolated private static func parse(_ text: String) async -> MarkdownDocument {
        await Task.detached(priority: .userInitiated) { MarkdownParser.parse(text) }.value
    }

    // MARK: Links

    private func handleLink(_ url: URL, in document: MarkdownDocument) -> OpenURLAction.Result {
        guard let destination = InternalLink.destination(from: url) else {
            return openWeb(url, in: document)
        }
        if destination.hasPrefix("#") {
            let anchor = String(destination.dropFirst())
            if let index = blockIndex(forAnchor: anchor, in: document) {
                scrollTarget = index
            } else {
                linkError = "There's no section named “\(anchor)” in this document."
            }
            return .handled
        }
        // A DocC cross-reference: `doc:Functions` or `doc:Closures#Capturing-Values`.
        if let docC = WebLinks.docCRoute(destination, from: documentURL) {
            if docC.url == documentURL {
                if let fragment = docC.fragment, let index = blockIndex(forAnchor: fragment, in: document) {
                    scrollTarget = index
                }
            } else {
                navigator.push(docC)
            }
            return .handled
        }
        // A relative link such as `0302-concurrent-value.md` or `/docs/x.md`.
        guard let target = RemoteMarkdown.resolve(destination, against: documentURL), RemoteMarkdown.isRemote(target) else {
            linkError = "“\(destination)” can't be opened from here."
            return .handled
        }
        return openWeb(target, in: document)
    }

    private func openWeb(_ url: URL, in document: MarkdownDocument) -> OpenURLAction.Result {
        // A full link back into this same document only scrolls.
        if RemoteMarkdown.documentURL(for: url) == documentURL {
            if let fragment = url.fragment, let index = blockIndex(forAnchor: fragment, in: document) {
                scrollTarget = index
            }
            return .handled
        }
        if let result = WebLinks.open(url, navigator: navigator) { return result }
        linkError = "Links of this kind (\(url.scheme ?? "unknown"):) can't be opened from a document."
        return .handled
    }

    private func blockIndex(forAnchor anchor: String, in document: MarkdownDocument) -> Int? {
        let decoded = anchor.removingPercentEncoding ?? anchor
        return document.anchors[decoded] ?? document.anchors[decoded.lowercased()] ?? document.anchors[Slugger.baseSlug(decoded)]
    }
}
