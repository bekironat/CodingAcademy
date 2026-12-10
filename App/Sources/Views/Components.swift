import StudyCore
import SwiftUI

extension TrackKind {
    var tint: Color {
        switch self {
        case .intro: .green
        case .cheatsheet: .blue
        case .interview: .orange
        case .deepDive: .indigo
        }
    }
}

extension Track {
    var tint: Color { kind.tint }
    var title: String { kind.title }
    var systemImage: String { kind.systemImage }
}

extension LanguageInfo {
    /// The manifest's colour name as a SwiftUI colour.
    var tint: Color {
        switch color.lowercased() {
        case "red": .red
        case "orange": .orange
        case "yellow": .yellow
        case "green": .green
        case "mint": .mint
        case "teal": .teal
        case "cyan": .cyan
        case "blue": .blue
        case "indigo": .indigo
        case "purple": .purple
        case "pink": .pink
        case "brown": .brown
        default: .accentColor
        }
    }
}

extension StudyKind {
    var reviewTint: Color { .teal }
}

struct ProgressRing: View {
    var progress: Double
    var lineWidth: CGFloat = 10
    var tint: Color = .accentColor

    var body: some View {
        ZStack {
            Circle().stroke(tint.opacity(0.18), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.001, min(progress, 1)))
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.snappy, value: progress)
        }
    }
}

/// "45 min", "1 h 20 min".
func formatMinutes(_ minutes: Int) -> String {
    if minutes < 60 { return "\(minutes) min" }
    let h = minutes / 60, m = minutes % 60
    return m == 0 ? "\(h) h" : "\(h) h \(m) min"
}

extension Day {
    var date: Date { startDate() }

    func formatted(_ style: Date.FormatStyle) -> String { date.formatted(style) }

    var relativeName: String {
        let today = Day.today()
        if self == today { return "today" }
        if self == today.adding(1) { return "tomorrow" }
        if self == today.adding(-1) { return "yesterday" }
        return date.formatted(.dateTime.day().month(.abbreviated).year())
    }
}

/// Check circle that records a plan item as done (or undoes it).
struct CheckButton: View {
    var isDone: Bool
    var tint: Color
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                .font(.title2)
                .foregroundStyle(isDone ? tint : Color.secondary)
                .contentTransition(.symbolEffect(.replace))
                .frame(minWidth: 32, minHeight: 32)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isDone ? "Mark as not done" : "Mark as done")
    }
}

struct UnitTitle: View {
    let unit: StudyUnit
    var showGroup = false
    @Environment(StudyStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if !unit.label.isEmpty {
                Text(unit.label)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(unit.track.tint)
            }
            Text(unit.title)
                .font(.body)
                .foregroundStyle(.primary)
                .multilineTextAlignment(.leading)
            if showGroup, let group = store.catalog.group(unit.groupID) {
                Text([group.label, group.title].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct StatTile: View {
    let title: String
    let value: String
    let systemImage: String
    var tint: Color = .accentColor

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: systemImage)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title2.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(tint)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14))
    }
}

/// A row that opens a unit in the current tab.
///
/// On macOS a `NavigationLink` row inside a `List` opens through list selection. After Back
/// the row stays selected, so clicking the same row again does nothing. On the Mac the row is a
/// plain button that pushes onto the tab's path on every click. iOS keeps the standard link.
struct UnitLink<Label: View>: View {
    let route: UnitRoute
    @ViewBuilder var label: Label
    @Environment(\.unitNavigator) private var navigator

    var body: some View {
        #if os(macOS)
        Button {
            navigator.push(route)
        } label: {
            HStack(spacing: 8) {
                label
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        #else
        NavigationLink(value: AppRoute.unit(route)) { label }
        #endif
    }
}
