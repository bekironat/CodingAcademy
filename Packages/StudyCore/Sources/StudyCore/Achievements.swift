import Foundation

/// The numbers badges are earned from, gathered by the app.
public struct AchievementStats: Sendable, Hashable {
    public var bestStreak = 0
    /// Lessons, lectures and interview sections done, in every language.
    public var unitsLearned = 0
    public var reviews = 0
    /// Cards, questions and exercises graded in practice.
    public var practiceGraded = 0
    public var minutesStudied = 0
    /// Days the whole plan was done.
    public var goalDays = 0
    /// Parts and phases finished (skills unlocked).
    public var skillsUnlocked = 0
    /// Tracks finished, as (track ID, title).
    public var finishedTracks: [FinishedTrack] = []

    public struct FinishedTrack: Sendable, Hashable {
        public var id: String
        public var title: String
        public init(id: String, title: String) {
            self.id = id
            self.title = title
        }
    }

    public init() {}
}

/// A milestone, earned or still ahead.
public struct Badge: Sendable, Hashable, Identifiable {
    public enum Kind: String, Sendable, Hashable {
        case streak, learning, review, practice, time, goal, skill, track
    }

    public var id: String
    public var kind: Kind
    public var title: String
    public var detail: String
    public var systemImage: String
    public var progress: Int
    public var target: Int

    public var isEarned: Bool { progress >= target }
    public var fraction: Double { target == 0 ? 1 : min(1, Double(progress) / Double(target)) }
}

public enum Achievements {
    private struct Rule {
        var id: String, kind: Badge.Kind, title: String, detail: String, image: String
        var value: KeyPath<AchievementStats, Int>, target: Int
    }

    private static var rules: [Rule] { [
        Rule(id: "streak-3", kind: .streak, title: "Warming Up", detail: "Study 3 days in a row", image: "flame", value: \.bestStreak, target: 3),
        Rule(id: "streak-7", kind: .streak, title: "One Week Strong", detail: "Study 7 days in a row", image: "flame.fill", value: \.bestStreak, target: 7),
        Rule(id: "streak-30", kind: .streak, title: "Habit Formed", detail: "Study 30 days in a row", image: "flame.circle.fill", value: \.bestStreak, target: 30),
        Rule(id: "streak-100", kind: .streak, title: "Unstoppable", detail: "Study 100 days in a row", image: "bolt.heart.fill", value: \.bestStreak, target: 100),
        Rule(id: "units-1", kind: .learning, title: "First Steps", detail: "Finish your first lesson", image: "figure.walk", value: \.unitsLearned, target: 1),
        Rule(id: "units-10", kind: .learning, title: "Getting Serious", detail: "Finish 10 lessons, lectures or sections", image: "book.fill", value: \.unitsLearned, target: 10),
        Rule(id: "units-50", kind: .learning, title: "Bookworm", detail: "Finish 50 lessons, lectures or sections", image: "books.vertical.fill", value: \.unitsLearned, target: 50),
        Rule(id: "skills-1", kind: .skill, title: "New Skill", detail: "Finish a whole part or phase", image: "wrench.and.screwdriver.fill", value: \.skillsUnlocked, target: 1),
        Rule(id: "skills-5", kind: .skill, title: "Skill Stack", detail: "Finish 5 parts or phases", image: "square.stack.3d.up.fill", value: \.skillsUnlocked, target: 5),
        Rule(id: "goal-7", kind: .goal, title: "Plan Crusher", detail: "Finish the whole daily plan on 7 days", image: "checkmark.seal.fill", value: \.goalDays, target: 7),
        Rule(id: "goal-30", kind: .goal, title: "Clockwork", detail: "Finish the whole daily plan on 30 days", image: "clock.badge.checkmark.fill", value: \.goalDays, target: 30),
        Rule(id: "reviews-25", kind: .review, title: "Memory Keeper", detail: "Do 25 spaced reviews", image: "arrow.triangle.2.circlepath", value: \.reviews, target: 25),
        Rule(id: "reviews-100", kind: .review, title: "Long-Term Memory", detail: "Do 100 spaced reviews", image: "brain.head.profile", value: \.reviews, target: 100),
        Rule(id: "practice-100", kind: .practice, title: "Card Shark", detail: "Grade 100 cards, questions or exercises", image: "rectangle.on.rectangle.angled", value: \.practiceGraded, target: 100),
        Rule(id: "practice-500", kind: .practice, title: "Drill Master", detail: "Grade 500 cards, questions or exercises", image: "target", value: \.practiceGraded, target: 500),
        Rule(id: "time-600", kind: .time, title: "Ten Hours In", detail: "Study for 10 hours", image: "hourglass", value: \.minutesStudied, target: 600),
        Rule(id: "time-3000", kind: .time, title: "Fifty Hours", detail: "Study for 50 hours", image: "hourglass.bottomhalf.filled", value: \.minutesStudied, target: 3000),
    ] }

    /// Every badge, earned ones first within each kind's order. Finished tracks add one badge each.
    public static func badges(for stats: AchievementStats) -> [Badge] {
        let fixed = rules.map {
            Badge(id: $0.id, kind: $0.kind, title: $0.title, detail: $0.detail, systemImage: $0.image,
                  progress: stats[keyPath: $0.value], target: $0.target)
        }
        let tracks = stats.finishedTracks.map {
            Badge(id: "track-\($0.id)", kind: .track, title: "Finished", detail: $0.title,
                  systemImage: "graduationcap.fill", progress: 1, target: 1)
        }
        return fixed + tracks
    }

    /// Badges earned in `new` that weren't in `seen`.
    public static func newlyEarned(_ badges: [Badge], seen: Set<String>) -> [Badge] {
        badges.filter { $0.isEarned && !seen.contains($0.id) }
    }
}
