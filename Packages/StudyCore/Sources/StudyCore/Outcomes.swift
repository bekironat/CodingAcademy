import Foundation

/// What studying a language is for: the work it leads to, and what each part of each track
/// lets you build and adds to your career. Read from `Content/<language>/outcomes.json`.
public struct SkillOutcomes: Codable, Sendable, Hashable {
    /// A paragraph on where the language is used and why it's worth learning.
    public var summary: String
    public var roles: [Role]
    public var skills: [Skill]

    public struct Role: Codable, Sendable, Hashable, Identifiable {
        public var title: String
        public var detail: String
        public var id: String { title }

        public init(title: String, detail: String) {
            self.title = title
            self.detail = detail
        }
    }

    /// One part or phase of a track, unlocked when every lesson in it is done.
    public struct Skill: Codable, Sendable, Hashable, Identifiable {
        public var track: TrackKind
        /// The group's label in the Markdown: "Part I", "Phase II".
        public var group: String
        /// One line on the new ability: "Write and ship a small command-line tool".
        public var headline: String
        /// Things you can now build or do.
        public var canDo: [String]
        /// What it adds to your career.
        public var career: String

        public var id: String { "\(track.rawValue)/\(group)" }

        public init(track: TrackKind, group: String, headline: String, canDo: [String], career: String) {
            self.track = track
            self.group = group
            self.headline = headline
            self.canDo = canDo
            self.career = career
        }
    }

    public init(summary: String, roles: [Role], skills: [Skill]) {
        self.summary = summary
        self.roles = roles
        self.skills = skills
    }

    public static func decode(_ data: Data) throws -> SkillOutcomes {
        try JSONDecoder().decode(SkillOutcomes.self, from: data)
    }

    public static let empty = SkillOutcomes(summary: "", roles: [], skills: [])
}

/// A skill matched to its part of the catalog, with how far along it is.
public struct SkillProgress: Sendable, Hashable, Identifiable {
    public var skill: SkillOutcomes.Skill
    public var group: UnitGroup
    public var track: Track
    public var done: Int
    public var total: Int
    /// When the last lesson of the part was done.
    public var unlockedOn: Day?

    public var id: String { group.id }
    public var isUnlocked: Bool { total > 0 && done >= total }
    public var fraction: Double { total == 0 ? 0 : Double(done) / Double(total) }
}

extension SkillOutcomes {
    /// Every skill whose part exists in the catalog, in track then part order.
    public func progress(language: String, catalog: Catalog, log: StudyLog) -> [SkillProgress] {
        skills.compactMap { skill -> SkillProgress? in
            let track = Track(language: language, kind: skill.track)
            guard let group = catalog[track].groups.first(where: { $0.label == skill.group }) else { return nil }
            let units: [StudyUnit] = group.unitIDs.compactMap { catalog.unit($0) }.filter { !$0.isReference }
            let days: [Day] = units.compactMap { log.learnedDay[$0.id] }
            let unlocked: Day? = !units.isEmpty && days.count == units.count ? days.max() : nil
            return SkillProgress(skill: skill, group: group, track: track, done: days.count, total: units.count,
                                 unlockedOn: unlocked)
        }
    }
}
