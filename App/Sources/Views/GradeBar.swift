import StudyCore
import SwiftUI

extension RecallGrade {
    var tint: Color {
        switch self {
        case .missed: .red
        case .partly: .orange
        case .got: .green
        }
    }

    /// Lowest first, the order the buttons appear in.
    static let ordered: [RecallGrade] = [.missed, .partly, .got]
}

/// "How did you do?" with Missed / Partly / Got It. The chosen grade is filled in.
struct GradeBar: View {
    var title: String
    var selected: RecallGrade?
    var action: (RecallGrade) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.semibold))
            HStack(spacing: 8) {
                ForEach(RecallGrade.ordered, id: \.self) { grade in
                    if grade == selected {
                        Button { action(grade) } label: { label(grade) }
                            .buttonStyle(.borderedProminent)
                            .tint(grade.tint)
                    } else {
                        Button { action(grade) } label: { label(grade) }
                            .buttonStyle(.bordered)
                            .tint(grade.tint)
                    }
                }
            }
        }
        .sensoryFeedback(.selection, trigger: selected)
    }

    private func label(_ grade: RecallGrade) -> some View {
        Label(grade.title, systemImage: grade.systemImage)
            .font(.subheadline.weight(.medium))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 2)
    }
}

/// What a grade does to the schedule, in one line.
func scheduleHint(for grade: RecallGrade, nextReview: Day?) -> String {
    let when = nextReview.map { "Next review \($0.relativeName)." } ?? ""
    switch grade {
    case .got: return nextReview == nil ? "Nice. No review needed for now." : "Nice. \(when)"
    case .partly: return "It'll come back at the same interval. \(when)"
    case .missed: return "It'll come back tomorrow, then at growing intervals."
    }
}
