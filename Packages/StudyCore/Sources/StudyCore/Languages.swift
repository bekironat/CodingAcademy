import Foundation

/// What kind of subject an entry is. The app groups subjects by category in its pickers.
public enum SubjectCategory: String, Codable, Sendable, Hashable, CaseIterable, Identifiable {
    /// A programming language: Rust, C#, Swift.
    case language
    /// Language-neutral computer science: data structures, algorithms, concurrency, systems.
    case fundamentals
    /// A game engine. Coding Academy ships none; the case stays so the manifest format is shared
    /// with GameDev Academy.
    case engine

    public var id: String { rawValue }

    /// Plural heading for a group of subjects: "Languages".
    public var title: String {
        switch self {
        case .language: "Languages"
        case .fundamentals: "Computer Science"
        case .engine: "Game Engines"
        }
    }
}

/// One subject in the academy (a programming language), as listed in `Content/languages.json`.
///
/// Adding a language is a content change only: write its Markdown files, add an entry here,
/// and the app picks it up. Nothing in the code names a particular language.
public struct LanguageInfo: Codable, Sendable, Hashable, Identifiable {
    /// Short, stable ID used in unit IDs and links: `rust`. Never rename it once people have
    /// progress, because every unit ID starts with it.
    public var id: String
    /// Display name: "Rust".
    public var name: String
    /// SF Symbol shown next to the name.
    public var systemImage: String
    /// Accent colour name: one of red, orange, yellow, green, mint, teal, cyan, blue, indigo,
    /// purple, pink, brown.
    public var color: String
    /// One line about the version the material targets: "Rust 1.91 · 2024 edition".
    public var version: String?
    /// Language (or game engine). Optional in the JSON; entries without it are languages.
    public var category: SubjectCategory
    public var tracks: [TrackFile]
    /// Optional path inside `Content/` (without `.json`) of what each part lets you build and
    /// what it adds to a career (see `SkillOutcomes`).
    public var outcomes: String?
    /// Optional path inside `Content/` (without `.md`) of the placement quiz (see `PlacementBank`).
    public var placement: String?
    /// Course goals this subject is suggested for (`CourseGoal.manifestTag`): `systems`, `backend`…
    public var goals: [String]

    public struct TrackFile: Codable, Sendable, Hashable {
        public var kind: TrackKind
        /// Path inside `Content/`, without extension: `rust/intro`.
        public var file: String
        /// Full title of the document: "Rust from Zero".
        public var title: String
        /// Optional model answers for the track's question sections (see `AnswerKey`).
        public var answers: String?
        /// Optional multiple-choice exercises for the track's lectures (see `ExerciseSet`).
        public var exercises: String?
        /// Optional code and diagram examples for the track's flashcards (see `CardExampleSet`).
        public var cardExamples: String?
        /// Optional key points for grading mock-interview answers (see `KeyPointSet`).
        public var keyPoints: String?

        public init(kind: TrackKind, file: String, title: String, answers: String? = nil,
                    exercises: String? = nil, cardExamples: String? = nil, keyPoints: String? = nil) {
            self.kind = kind
            self.file = file
            self.title = title
            self.answers = answers
            self.exercises = exercises
            self.cardExamples = cardExamples
            self.keyPoints = keyPoints
        }
    }

    public init(id: String, name: String, systemImage: String, color: String, version: String?,
                category: SubjectCategory = .language, tracks: [TrackFile], outcomes: String? = nil,
                placement: String? = nil, goals: [String] = []) {
        self.id = id
        self.name = name
        self.systemImage = systemImage
        self.color = color
        self.version = version
        self.category = category
        self.tracks = tracks
        self.outcomes = outcomes
        self.placement = placement
        self.goals = goals
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, systemImage, color, version, category, tracks, outcomes, placement, goals
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        systemImage = try container.decode(String.self, forKey: .systemImage)
        color = try container.decode(String.self, forKey: .color)
        version = try container.decodeIfPresent(String.self, forKey: .version)
        category = try container.decodeIfPresent(SubjectCategory.self, forKey: .category) ?? .language
        tracks = try container.decode([TrackFile].self, forKey: .tracks)
        outcomes = try container.decodeIfPresent(String.self, forKey: .outcomes)
        placement = try container.decodeIfPresent(String.self, forKey: .placement)
        goals = try container.decodeIfPresent([String].self, forKey: .goals) ?? []
    }

    public func file(for kind: TrackKind) -> TrackFile? { tracks.first { $0.kind == kind } }

    /// The language's tracks in `TrackKind` order.
    public var trackList: [Track] {
        TrackKind.allCases.filter { file(for: $0) != nil }.map { Track(language: id, kind: $0) }
    }
}

/// The subjects of one category, for grouped pickers.
public struct SubjectGroup: Sendable, Hashable, Identifiable {
    public var category: SubjectCategory
    public var subjects: [LanguageInfo]
    public var id: SubjectCategory { category }
}

/// `Content/languages.json`.
public struct ContentManifest: Codable, Sendable, Hashable {
    public var languages: [LanguageInfo]

    public init(languages: [LanguageInfo]) {
        self.languages = languages
    }

    public static func decode(_ data: Data) throws -> ContentManifest {
        try JSONDecoder().decode(ContentManifest.self, from: data)
    }

    public func language(_ id: String) -> LanguageInfo? { languages.first { $0.id == id } }

    /// The subjects grouped by category, in `SubjectCategory` order, keeping manifest order inside
    /// each group. Empty categories are left out.
    public var groups: [SubjectGroup] {
        SubjectCategory.allCases.compactMap { category in
            let subjects = languages.filter { $0.category == category }
            return subjects.isEmpty ? nil : SubjectGroup(category: category, subjects: subjects)
        }
    }

    public static let empty = ContentManifest(languages: [])
}
