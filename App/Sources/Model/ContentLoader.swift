import Foundation
import StudyCore

/// Reads `Content/languages.json` and every Markdown file it lists, and cuts them into study units.
enum ContentLoader {
    struct Loaded: Sendable {
        var manifest: ContentManifest
        var contents: [Track: TrackContent]
    }

    private static func url(_ path: String, extension ext: String) -> URL? {
        Bundle.main.resourceURL?.appendingPathComponent("Content").appendingPathComponent(path + "." + ext)
    }

    private static func read(_ path: String) -> String? {
        guard let url = url(path, extension: "md") else { return nil }
        return try? String(contentsOf: url, encoding: .utf8)
    }

    static func manifest() -> ContentManifest {
        guard let url = url("languages", extension: "json"), let data = try? Data(contentsOf: url),
              let manifest = try? ContentManifest.decode(data) else { return .empty }
        return manifest
    }

    static func load() async -> Loaded {
        let manifest = manifest()
        let jobs = manifest.languages.flatMap { language in
            language.tracks.map { (Track(language: language.id, kind: $0.kind), $0) }
        }
        let contents = await withTaskGroup(of: (Track, TrackContent?).self) { group in
            for (track, file) in jobs {
                group.addTask(priority: .userInitiated) {
                    guard let text = read(file.file) else { return (track, nil) }
                    var content = CatalogBuilder.build(text, spec: .spec(for: track))
                    if let answers = file.answers.flatMap(read) {
                        content.attachAnswers(answers)
                    }
                    // Exercises and card examples are optional: a track without them still loads.
                    if let exercises = file.exercises.flatMap(read) {
                        content.attachExercises(exercises)
                    }
                    if let examples = file.cardExamples.flatMap(read) {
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
        return Loaded(manifest: manifest, contents: contents)
    }
}
