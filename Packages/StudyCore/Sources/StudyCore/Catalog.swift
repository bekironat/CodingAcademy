import Foundation

/// The four kinds of material every language has.
public enum TrackKind: String, Codable, Sendable, CaseIterable, Identifiable {
    /// A beginner's tour of the language, lesson by lesson.
    case intro
    /// Syntax and standard-library lookup. Browsable, never scheduled.
    case cheatsheet
    /// Interview questions with model answers. Its sections come back as spaced reviews.
    case interview
    /// Long lectures on how the language really works.
    case deepDive

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .intro: "Introduction"
        case .cheatsheet: "Cheat Sheet"
        case .interview: "Interview"
        case .deepDive: "Deep Dive"
        }
    }

    /// What one unit of this kind is called.
    public var unitNoun: String {
        switch self {
        case .intro: "lessons"
        case .cheatsheet: "sections"
        case .interview: "sections"
        case .deepDive: "lectures"
        }
    }

    public var systemImage: String {
        switch self {
        case .intro: "book"
        case .cheatsheet: "list.bullet.rectangle"
        case .interview: "person.2.wave.2"
        case .deepDive: "graduationcap"
        }
    }

    /// Whether the daily planner hands out this kind's units as new material.
    public var isScheduled: Bool { self != .cheatsheet }

    /// Whether every studied unit comes back as spaced reviews. Units of other kinds (deep-dive
    /// lectures) join the reviews only when you grade yourself "Partly" or "Missed" on them.
    public var isReviewed: Bool { self == .interview }

    /// Kinds whose units can come back as reviews, in the order due reviews are listed.
    public static let reviewOrder: [TrackKind] = [.interview, .deepDive]

    /// Kinds the planner schedules, in the order a day's plan lists them.
    public static let scheduled: [TrackKind] = [.intro, .deepDive, .interview]
}

/// One kind of material for one language: `rust/intro`, `rust/deepDive`.
public struct Track: Codable, Sendable, Hashable, Identifiable, CustomStringConvertible {
    /// The language's ID from the content manifest, such as `rust`.
    public var language: String
    public var kind: TrackKind

    public init(language: String, kind: TrackKind) {
        self.language = language
        self.kind = kind
    }

    /// Also the prefix of every unit ID in the track.
    public var id: String { "\(language)/\(kind.rawValue)" }
    public var description: String { id }

    /// `rust/intro/lesson-01` → `rust/intro`.
    public init?(unitID: String) {
        let parts = unitID.split(separator: "/", maxSplits: 2)
        guard parts.count >= 2, let kind = TrackKind(rawValue: String(parts[1])) else { return nil }
        self.init(language: String(parts[0]), kind: kind)
    }
}

/// One thing you can study and mark as done: a lecture or a cheatsheet section.
public struct StudyUnit: Codable, Sendable, Hashable, Identifiable {
    /// Stable across content revisions: `rust/deepDive/lecture-01`, `rust/interview/ownership`.
    public var id: String
    public var track: Track
    /// Short label shown before the title: "Lesson 01", "§8".
    public var label: String
    public var title: String
    public var groupID: String
    /// Estimated study time for a first pass.
    public var minutes: Int
    /// Reference material is browsable but never scheduled.
    public var isReference: Bool
    /// Top-level block indexes of this unit in its track's parsed document.
    public var blocks: Range<Int>

    public init(id: String, track: Track, label: String, title: String, groupID: String,
                minutes: Int, isReference: Bool, blocks: Range<Int>) {
        self.id = id
        self.track = track
        self.label = label
        self.title = title
        self.groupID = groupID
        self.minutes = minutes
        self.isReference = isReference
        self.blocks = blocks
    }

    /// Minutes a spaced review of this unit is expected to take (a focused re-read).
    public var reviewMinutes: Int { max(3, Int((Double(minutes) * 0.3).rounded())) }

    public var displayTitle: String { label.isEmpty ? title : "\(label) · \(title)" }
}

/// A part or phase of a track.
public struct UnitGroup: Codable, Sendable, Hashable, Identifiable {
    public var id: String
    public var label: String
    public var title: String
    public var unitIDs: [String]

    public init(id: String, label: String, title: String, unitIDs: [String]) {
        self.id = id
        self.label = label
        self.title = title
        self.unitIDs = unitIDs
    }
}

public struct TrackCatalog: Codable, Sendable, Hashable {
    public var track: Track
    public var groups: [UnitGroup]
    /// Units in study order.
    public var units: [StudyUnit]

    public init(track: Track, groups: [UnitGroup], units: [StudyUnit]) {
        self.track = track
        self.groups = groups
        self.units = units
    }

    /// Units that the planner schedules (everything except reference material).
    public var studyUnits: [StudyUnit] { units.filter { !$0.isReference } }

    public var totalMinutes: Int { studyUnits.reduce(0) { $0 + $1.minutes } }

    /// The unit whose blocks contain `block`, or the first unit after it
    /// (for anchors on group headings or skipped sections).
    public func unit(containingBlock block: Int) -> StudyUnit? {
        units.first(where: { $0.blocks.contains(block) })
            ?? units.filter { $0.blocks.lowerBound > block }.min(by: { $0.blocks.lowerBound < $1.blocks.lowerBound })
    }
}

/// Every track of every language.
public struct Catalog: Codable, Sendable, Hashable {
    public var tracks: [TrackCatalog]

    public init(tracks: [TrackCatalog]) {
        self.tracks = tracks
        var index: [String: StudyUnit] = [:]
        for unit in tracks.flatMap(\.units) { index[unit.id] = unit }
        self.index = index
    }

    private var index: [String: StudyUnit] = [:]

    private enum CodingKeys: String, CodingKey { case tracks }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(tracks: try container.decode([TrackCatalog].self, forKey: .tracks))
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(tracks, forKey: .tracks)
    }

    public static let empty = Catalog(tracks: [])

    /// The tracks of one language, in `TrackKind` order.
    public func tracks(for language: String) -> [TrackCatalog] {
        tracks.filter { $0.track.language == language }
    }

    public subscript(track: Track) -> TrackCatalog {
        tracks.first(where: { $0.track == track }) ?? TrackCatalog(track: track, groups: [], units: [])
    }

    public func unit(_ id: String) -> StudyUnit? { index[id] }

    public func group(_ id: String) -> UnitGroup? {
        tracks.lazy.flatMap(\.groups).first(where: { $0.id == id })
    }

    /// The next unit in study order within the same track.
    public func unit(after id: String) -> StudyUnit? {
        guard let unit = unit(id) else { return nil }
        let units = self[unit.track].units
        guard let i = units.firstIndex(where: { $0.id == id }), i + 1 < units.count else { return nil }
        return units[i + 1]
    }

    public func unit(before id: String) -> StudyUnit? {
        guard let unit = unit(id) else { return nil }
        let units = self[unit.track].units
        guard let i = units.firstIndex(where: { $0.id == id }), i > 0 else { return nil }
        return units[i - 1]
    }
}
