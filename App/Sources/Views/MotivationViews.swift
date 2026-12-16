import StudyCore
import SwiftUI

extension Badge.Kind {
    var tint: Color {
        switch self {
        case .streak: .orange
        case .learning: .green
        case .review: .teal
        case .practice: .pink
        case .time: .blue
        case .goal: .mint
        case .skill: .purple
        case .track: .yellow
        }
    }
}

/// A badge medallion: coloured when earned, grey with a progress ring when not.
struct BadgeMedal: View {
    var badge: Badge
    var size: CGFloat = 56

    var body: some View {
        ZStack {
            Circle()
                .fill(badge.isEarned ? AnyShapeStyle(badge.kind.tint.gradient) : AnyShapeStyle(Color.secondary.opacity(0.12)))
            if !badge.isEarned {
                ProgressRing(progress: badge.fraction, lineWidth: 3, tint: badge.kind.tint.opacity(0.7))
            }
            Image(systemName: badge.systemImage)
                .font(.system(size: size * 0.4, weight: .semibold))
                .foregroundStyle(badge.isEarned ? .white : .secondary)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

struct BadgeTile: View {
    var badge: Badge

    var body: some View {
        VStack(spacing: 6) {
            BadgeMedal(badge: badge)
            Text(badge.title)
                .font(.caption.weight(.semibold))
                .multilineTextAlignment(.center)
                .lineLimit(2)
            Text(badge.isEarned ? badge.detail : "\(min(badge.progress, badge.target))/\(badge.target) · \(badge.detail)")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(3)
        }
        .frame(maxWidth: .infinity)
        .opacity(badge.isEarned ? 1 : 0.75)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(badge.title), \(badge.isEarned ? "earned" : "not earned yet"). \(badge.detail)")
    }
}

/// Streak line for headers: the count, today's state and the freezes held.
struct StreakSummary: View {
    var status: StreakStatus
    var minimum: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 10) {
                HStack(spacing: 4) {
                    Image(systemName: status.todayCounts ? "flame.fill" : "flame")
                        .symbolEffect(.bounce, value: status.todayCounts)
                    Text(status.current == 0 ? "No streak yet" : status.current == 1 ? "1-day streak" : "\(status.current)-day streak")
                }
                .foregroundStyle(status.current > 0 ? .orange : .secondary)
                if status.freezes > 0 {
                    HStack(spacing: 2) {
                        Image(systemName: "snowflake")
                        Text("\(status.freezes)")
                    }
                    .foregroundStyle(.cyan)
                    .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(status.freezes) streak \(status.freezes == 1 ? "freeze" : "freezes")")
                }
            }
            .font(.subheadline.weight(.semibold))
            Text(caption)
                .font(.caption)
                .foregroundStyle(status.isAtRisk ? .orange : .secondary)
        }
    }

    private var caption: String {
        if status.todayCounts { return "Streak kept today" }
        if status.current == 0 { return "Study \(minimum) min to start a streak" }
        if status.freezes > 0 { return "Study \(minimum) min today, or a freeze covers it" }
        return "Study \(minimum) min today to keep it"
    }
}

// MARK: Celebrations

/// Shows the store's celebrations one at a time at the top of the window, with confetti and a haptic.
struct CelebrationOverlay: View {
    @Environment(StudyStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .top) {
            if let current = store.celebrations.first {
                if current.hasConfetti, !reduceMotion {
                    ConfettiView()
                        .id(current.id)
                        .allowsHitTesting(false)
                        .ignoresSafeArea()
                }
                CelebrationToast(celebration: current)
                    .id(current.id)
                    .padding(.horizontal)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .onTapGesture { withAnimation(.snappy) { store.dismissCelebration() } }
                    .task(id: current.id) {
                        try? await Task.sleep(for: .seconds(current.hasConfetti ? 5 : 3.5))
                        guard !Task.isCancelled else { return }
                        withAnimation(.snappy) { store.dismissCelebration() }
                    }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .animation(.spring(duration: 0.45, bounce: 0.3), value: store.celebrations.first?.id)
        .sensoryFeedback(trigger: store.celebrations.first?.id) { _, new in
            guard let new else { return nil }
            return new == "streak" ? .impact(weight: .medium) : .success
        }
    }
}

private struct CelebrationToast: View {
    var celebration: Celebration

    var body: some View {
        HStack(spacing: 14) {
            icon
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline)
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: 520)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.15), radius: 16, y: 6)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Dismisses")
    }

    @ViewBuilder
    private var icon: some View {
        switch celebration {
        case .badge(let badge):
            BadgeMedal(badge: badge, size: 48)
        case .skill:
            symbol("wrench.and.screwdriver.fill", .purple)
        case .goalDone:
            symbol("checkmark.seal.fill", .green)
        case .streakKept:
            symbol("flame.fill", .orange)
        }
    }

    private func symbol(_ name: String, _ tint: Color) -> some View {
        Image(systemName: name)
            .font(.title2.weight(.semibold))
            .foregroundStyle(.white)
            .frame(width: 48, height: 48)
            .background(tint.gradient, in: Circle())
            .symbolEffect(.bounce, options: .nonRepeating)
    }

    private var title: String {
        switch celebration {
        case .goalDone: "Today's goal is done!"
        case .streakKept(let n): n == 1 ? "Streak started" : "\(n)-day streak!"
        case .badge(let badge): "Badge earned: \(badge.title)"
        case .skill(let skill): "New skill: \(skill.skill.headline)"
        }
    }

    private var message: String {
        switch celebration {
        case .goalDone(let streak):
            streak > 1 ? "That's \(streak) days in a row. Anything more you do now comes off tomorrow." : "Great work. Anything more you do now comes off tomorrow."
        case .streakKept:
            "Today counts. Keep going to finish the whole plan."
        case .badge(let badge):
            badge.kind == .track ? "\(badge.title) \(badge.detail)." : badge.detail + "."
        case .skill(let skill):
            skill.skill.canDo.first.map { "You can now: \($0.prefix(1).lowercased() + $0.dropFirst())." } ?? skill.skill.career
        }
    }
}

/// A short burst of falling confetti.
struct ConfettiView: View {
    private struct Piece {
        var x: Double, delay: Double, speed: Double, spin: Double, drift: Double, size: Double, color: Color, isCircle: Bool
    }

    @State private var start = Date.now
    private let pieces: [Piece] = {
        let colors: [Color] = [.orange, .pink, .yellow, .green, .blue, .purple, .mint, .red]
        return (0..<90).map { _ in
            Piece(x: .random(in: 0...1), delay: .random(in: 0...0.6), speed: .random(in: 0.35...0.65),
                  spin: .random(in: -6...6), drift: .random(in: -40...40), size: .random(in: 6...11),
                  color: colors.randomElement()!, isCircle: .random())
        }
    }()
    private let duration = 3.2

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSince(start)
            Canvas { context, size in
                for piece in pieces {
                    let local = t - piece.delay
                    guard local > 0, local < duration else { continue }
                    let progress = local * piece.speed
                    let y = -20 + progress * (size.height + 40)
                    let x = piece.x * size.width + sin(local * 3 + piece.spin) * piece.drift
                    let fade = min(1, (duration - local) / 0.6)
                    var ctx = context
                    ctx.opacity = fade
                    ctx.translateBy(x: x, y: y)
                    ctx.rotate(by: .radians(local * piece.spin))
                    let rect = CGRect(x: -piece.size / 2, y: -piece.size / 4, width: piece.size, height: piece.isCircle ? piece.size : piece.size / 2)
                    ctx.fill(piece.isCircle ? Path(ellipseIn: rect) : Path(rect), with: .color(piece.color))
                }
            }
        }
    }
}

// MARK: Skills and career

/// What the current language leads to, and what each finished part lets you build.
struct SkillsView: View {
    @Environment(StudyStore.self) private var store

    var body: some View {
        let skills = store.skills
        let unlocked = skills.filter(\.isUnlocked).sorted { ($0.unlockedOn ?? .today()) > ($1.unlockedOn ?? .today()) }
        let started = skills.filter { !$0.isUnlocked && $0.done > 0 }.sorted { $0.fraction > $1.fraction }
        let ahead = skills.filter { $0.done == 0 }
        List {
            Section {
                if unlocked.isEmpty {
                    Text("Finish every lesson in a part or phase to unlock what it lets you do. Your first one is closer than you think.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                ForEach(unlocked) { SkillCard(skill: $0) }
            } header: {
                Text("What You Can Do Now · \(unlocked.count) of \(skills.count)")
            }

            if !started.isEmpty {
                Section("In Progress") {
                    ForEach(started) { SkillCard(skill: $0) }
                }
            }
            if let outcomes = store.currentOutcomes {
                Section {
                    Text(outcomes.summary)
                        .font(.subheadline)
                        .padding(.vertical, 4)
                    ForEach(outcomes.roles) { role in
                        VStack(alignment: .leading, spacing: 2) {
                            Label(role.title, systemImage: "briefcase.fill")
                                .font(.subheadline.weight(.semibold))
                            Text(role.detail)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 2)
                    }
                } header: {
                    Text("Where \(store.language?.name ?? "this") Can Take You")
                }
            }

            if !ahead.isEmpty {
                Section {
                    ForEach(ahead) { SkillCard(skill: $0, compact: true) }
                } header: {
                    Text("Ahead")
                } footer: {
                    Text("Each one unlocks when you finish every lesson, lecture or section in its part.")
                }
            }
        }
        .navigationTitle("Skills & Career")
        #if os(iOS)
        .listStyle(.insetGrouped)
        #endif
        .overlay {
            if skills.isEmpty {
                ContentUnavailableView("No Skills Yet", systemImage: "wrench.and.screwdriver",
                                       description: Text("This subject has no skills list yet."))
            }
        }
    }
}

private struct SkillCard: View {
    @Environment(StudyStore.self) private var store
    var skill: SkillProgress
    /// Just the headline and its part, for skills not started yet.
    var compact = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: skill.isUnlocked ? "checkmark.seal.fill" : skill.track.systemImage)
                    .font(.title3)
                    .foregroundStyle(skill.isUnlocked ? .purple : skill.track.tint)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(skill.skill.headline).font(.headline)
                    Text("\(store.title(of: skill.track)) · \(skill.group.label) · \(skill.group.title)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            if !compact {
                details
            }
        }
        .padding(.vertical, compact ? 2 : 6)
    }

    @ViewBuilder
    private var details: some View {
            if !skill.isUnlocked {
                HStack {
                    ProgressView(value: skill.fraction).tint(skill.track.tint)
                    Text("\(skill.done)/\(skill.total)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                ForEach(skill.skill.canDo, id: \.self) { item in
                    Label {
                        Text(item).font(.subheadline)
                    } icon: {
                        Image(systemName: skill.isUnlocked ? "checkmark" : "circle")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(skill.isUnlocked ? .green : .secondary)
                    }
                }
            }
            .opacity(skill.isUnlocked ? 1 : 0.75)
            Label {
                Text(skill.skill.career).font(.caption)
            } icon: {
                Image(systemName: "briefcase").font(.caption)
            }
            .foregroundStyle(.secondary)
            if let day = skill.unlockedOn {
                Text("Unlocked \(day.date.formatted(.dateTime.day().month(.wide).year()))")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            } else if let next = skill.group.unitIDs.compactMap({ store.catalog.unit($0) }).first(where: { !$0.isReference && !store.isLearned($0.id) }) {
                UnitLink(route: UnitRoute(unitID: next.id)) {
                    Label("Next: \(next.displayTitle)", systemImage: "arrow.right.circle")
                        .font(.caption.weight(.medium))
                }
            }
    }
}
