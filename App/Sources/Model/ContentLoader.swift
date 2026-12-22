import Foundation
import MarkdownCore
import StudyCore

/// Reads `Content/languages.json` and every Markdown file it lists, and cuts them into study units.
enum ContentLoader {
    struct Loaded: Sendable {
        var manifest: ContentManifest
        var contents: [Track: TrackContent]
        /// Language ID → what its parts let you build, and where it leads.
        var outcomes: [String: SkillOutcomes] = [:]
        /// Language ID → its placement quiz source (`placement.md`), for the course planner.
        var placement: [String: String] = [:]
        /// Language ID → the content version that was loaded.
        var versions: [String: ContentVersion] = [:]
        /// Interview question ID → its key points, for grading mock-interview answers.
        var keyPoints: [String: [KeyPoint]] = [:]
    }

    /// Where each file comes from: the app bundle, or a downloaded content pack that is newer
    /// (see `ContentPackStorage`).
    struct Source: Sendable {
        /// Subject ID → the folder of its active pack.
        var packs: [String: URL] = [:]

        func url(_ path: String, extension ext: String) -> URL? {
            if let subject = path.split(separator: "/").first, let folder = packs[String(subject)] {
                return folder.appending(path: ContentPack.fileName(path, extension: ext))
            }
            return Bundle.main.resourceURL?.appendingPathComponent("Content").appendingPathComponent(path + "." + ext)
        }

        func read(_ path: String) -> String? {
            guard let url = url(path, extension: "md") else { return nil }
            return try? String(contentsOf: url, encoding: .utf8)
        }
    }

    /// The bundled manifest, with the entries of downloaded packs swapped in.
    static func manifest() -> (ContentManifest, Source, versions: [String: ContentVersion]) {
        var manifest = ContentManifest.empty
        if let url = Bundle.main.resourceURL?.appending(path: "Content/languages.json"),
           let data = try? Data(contentsOf: url), let decoded = try? ContentManifest.decode(data) {
            manifest = decoded
        }
        var versions: [String: ContentVersion] = [:]
        for language in manifest.languages {
            versions[language.id] = ContentPackStorage.bundledVersion(language.id)
        }
        var source = Source()
        for (id, pack) in ContentPackStorage.activePacks() {
            source.packs[id] = pack.directory
            versions[id] = pack.version
            if let index = manifest.languages.firstIndex(where: { $0.id == id }) {
                manifest.languages[index] = pack.entry
            } else {
                manifest.languages.append(pack.entry)
            }
        }
        return (manifest, source, versions)
    }

    static func load() async -> Loaded {
        let (manifest, source, versions) = manifest()
        let jobs = manifest.languages.flatMap { language in
            language.tracks.map { (Track(language: language.id, kind: $0.kind), $0) }
        }
        let contents = await withTaskGroup(of: (Track, TrackContent?).self) { group in
            for (track, file) in jobs {
                group.addTask(priority: .userInitiated) {
                    guard let text = source.read(file.file) else { return (track, nil) }
                    var content = CatalogBuilder.build(text, spec: .spec(for: track))
                    if let answers = file.answers.flatMap(source.read) {
                        content.attachAnswers(answers)
                    }
                    // Exercises and card examples are optional: a track without them still loads.
                    if let exercises = file.exercises.flatMap(source.read) {
                        content.attachExercises(exercises)
                    }
                    if let examples = file.cardExamples.flatMap(source.read) {
                        content.attachCardExamples(examples)
                    }
                    return (track, content)
                }
            }
            var result: [Track: TrackContent] = [:]
            for await (track, content) in group {
                if let content { result[track] = content }
            }
            return result
        }
        var outcomes: [String: SkillOutcomes] = [:]
        for language in manifest.languages {
            guard let path = language.outcomes, let url = source.url(path, extension: "json"),
                  let data = try? Data(contentsOf: url), let decoded = try? SkillOutcomes.decode(data) else { continue }
            outcomes[language.id] = decoded
        }
        var placement: [String: String] = [:]
        for language in manifest.languages {
            if let text = language.placement.flatMap(source.read) { placement[language.id] = text }
        }
        var keyPoints: [String: [KeyPoint]] = [:]
        for language in manifest.languages {
            let track = Track(language: language.id, kind: .interview)
            guard let file = language.file(for: .interview), let text = file.keyPoints.flatMap(source.read),
                  let content = contents[track] else { continue }
            let built = KeyPointSet.build(text, questions: content.interviewQuestions, units: content.catalog.units)
            keyPoints.merge(built.points) { a, _ in a }
        }
        return Loaded(manifest: manifest, contents: contents, outcomes: outcomes, placement: placement, versions: versions,
                      keyPoints: keyPoints)
    }
}

/// What's derived from the content once it's loaded: term links, the concept graph and search.
///
/// Each language has its own glossary (from its deep dive's Key definitions) and its own concept
/// graph, so a Rust lesson never links to a C# term.
struct LearningAids: Sendable {
    /// Language ID → glossary of that language's Key definitions.
    var glossaries: [String: Glossary] = [:]
    /// Unit → its blocks with glossary terms linked; same count and order as the unit's blocks.
    var linkedBlocks: [String: [MarkdownBlock]] = [:]
    /// Language ID → how that language's lectures build on each other.
    var graphs: [String: ConceptGraph] = [:]
    var search = SearchIndex()

    /// The card with this ID, from whichever language defines it.
    func card(_ id: String) -> Flashcard? {
        if let language = id.split(separator: "/").first, let card = glossaries[String(language)]?.cards[id] {
            return card
        }
        return glossaries.values.lazy.compactMap { $0.cards[id] }.first
    }

    /// The card a `glossary:` link destination points to.
    func card(forDestination destination: String) -> Flashcard? {
        guard destination.hasPrefix(Glossary.linkPrefix) else { return nil }
        return card(String(destination.dropFirst(Glossary.linkPrefix.count)))
    }

    func graph(for unitID: String) -> ConceptGraph? {
        unitID.split(separator: "/").first.flatMap { graphs[String($0)] }
    }

    static func build(_ contents: [Track: TrackContent], manifest: ContentManifest) -> LearningAids {
        var aids = LearningAids()
        for language in manifest.languages {
            // Key definitions live in the deep dive; the other tracks link to them.
            guard let deepDive = contents[Track(language: language.id, kind: .deepDive)] else { continue }
            let glossary = Glossary(cards: deepDive.flashcards, catalog: deepDive.catalog)
            aids.glossaries[language.id] = glossary
            var used: [String: [String]] = [:]
            for track in language.trackList {
                guard let content = contents[track] else { continue }
                for unit in content.catalog.units {
                    let (blocks, cardIDs) = glossary.link(content.blocks(of: unit), in: unit)
                    aids.linkedBlocks[unit.id] = blocks
                    used[unit.id] = cardIDs
                }
            }
            aids.graphs[language.id] = ConceptGraph(content: deepDive, usedTerms: used)
        }
        aids.search = SearchIndex(contents: manifest.languages.flatMap(\.trackList).compactMap { contents[$0] })
        return aids
    }
}
