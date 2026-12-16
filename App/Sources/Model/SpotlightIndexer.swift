import CoreSpotlight
import Foundation
import MarkdownCore
import StudyCore
import UniformTypeIdentifiers

/// Puts every section of every language in the system search, so searching "borrow checker" on
/// the device opens the right lecture. Reindexes only when the bundled content changes.
enum SpotlightIndexer {
    private static let versionKey = "spotlightContentVersion"

    static func index(catalog: Catalog, manifest: ContentManifest, contents: [Track: TrackContent]) {
        Task.detached(priority: .utility) {
            let version = contentVersion(catalog)
            guard UserDefaults.standard.string(forKey: versionKey) != version else { return }
            var items: [CSSearchableItem] = []
            for language in manifest.languages {
                for track in language.trackList {
                    guard let content = contents[track] else { continue }
                    let trackTitle = language.file(for: track.kind)?.title ?? track.kind.title
                    let terms = Dictionary(grouping: content.flashcards, by: \.unitID)
                    for unit in content.catalog.units {
                        let attributes = CSSearchableItemAttributeSet(contentType: .text)
                        attributes.title = unit.displayTitle
                        let text = content.blocks(of: unit).lazy
                            .filter { if case .codeBlock = $0 { false } else { true } }
                            .map(\.plainText).prefix(6).joined(separator: " ")
                        attributes.contentDescription = String(text.prefix(300))
                        attributes.keywords = [trackTitle, language.name] + (terms[unit.id]?.map(\.termText) ?? [])
                        items.append(CSSearchableItem(uniqueIdentifier: unit.id, domainIdentifier: track.id,
                                                      attributeSet: attributes))
                    }
                }
            }
            let index = CSSearchableIndex.default()
            do {
                try await index.deleteAllSearchableItems()
                try await index.indexSearchableItems(items)
                UserDefaults.standard.set(version, forKey: versionKey)
            } catch {
                // Spotlight is a convenience; the in-app search still works.
            }
        }
    }

    private static func contentVersion(_ catalog: Catalog) -> String {
        // A stable digest: Hasher is seeded per launch.
        let ids = catalog.tracks.flatMap(\.units).map { "\($0.id)|\($0.title)" }.joined(separator: "\n")
        var h: UInt64 = 1469598103934665603
        for byte in ids.utf8 { h = (h ^ UInt64(byte)) &* 1099511628211 }
        return "v1-\(h)"
    }
}
