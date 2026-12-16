import StudyCore

/// A moment the app celebrates with a toast (and confetti for the big ones).
enum Celebration: Identifiable, Equatable {
    /// The whole daily plan is done.
    case goalDone(streak: Int)
    /// Enough study today to keep the streak going.
    case streakKept(Int)
    case badge(Badge)
    /// A part or phase finished: something new you can build.
    case skill(SkillProgress)

    var id: String {
        switch self {
        case .goalDone: "goal"
        case .streakKept: "streak"
        case .badge(let badge): "badge:" + badge.id
        case .skill(let skill): "skill:" + skill.id
        }
    }

    var hasConfetti: Bool {
        if case .streakKept = self { false } else { true }
    }
}
