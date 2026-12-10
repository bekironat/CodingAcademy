#if os(iOS)
import ActivityKit
import StudyCore
import SwiftUI
import WidgetKit

extension Track {
    /// The track colours of the app (see `TrackKind.tint` there).
    var activityTint: Color {
        switch kind {
        case .intro: .green
        case .cheatsheet: .blue
        case .interview: .orange
        case .deepDive: .indigo
        }
    }
}

/// The study session on the Lock Screen and in the Dynamic Island.
struct StudySessionLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: StudySessionAttributes.self) { context in
            LockScreenSessionView(state: context.state)
                .padding(16)
                .activityBackgroundTint(Color.black.opacity(0.55))
                .activitySystemActionForegroundColor(.white)
                .widgetURL(URL(string: "codingacademy://next"))
        } dynamicIsland: { context in
            let state = context.state
            let tint = state.isReview ? Color.teal : (state.currentTrack?.activityTint ?? .green)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    SessionRing(progress: state.progress, tint: tint)
                        .frame(width: 44, height: 44)
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    RemainingText(state: state)
                        .font(.title3.weight(.semibold).monospacedDigit())
                        .multilineTextAlignment(.trailing)
                        .frame(width: 76, height: 44, alignment: .trailing)
                        .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(state.isComplete ? "Today's goal is done" : (state.isReview ? "Review" : state.currentLabel))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(state.currentTitle ?? "\(state.streak)-day streak")
                            .font(.headline)
                            .lineLimit(2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("\(state.doneItems) of \(state.totalItems) done · \(state.doneMinutes) of \(state.plannedMinutes) min")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            } compactLeading: {
                SessionRing(progress: state.progress, tint: tint)
                    .frame(width: 18, height: 18)
            } compactTrailing: {
                RemainingText(state: state)
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .frame(maxWidth: 48)
            } minimal: {
                SessionRing(progress: state.progress, tint: tint)
                    .frame(width: 18, height: 18)
            }
            .widgetURL(URL(string: "codingacademy://next"))
            .keylineTint(tint)
        }
    }
}

/// Minutes left, counting down toward the estimated end while the plan isn't done.
private struct RemainingText: View {
    let state: StudySessionAttributes.ContentState

    var body: some View {
        if state.isComplete {
            Image(systemName: "checkmark.seal.fill").foregroundStyle(.green)
        } else if state.estimatedEnd > .now {
            Text(timerInterval: Date.now...state.estimatedEnd, countsDown: true, showsHours: false)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        } else {
            Text("\(state.remainingMinutes)m")
        }
    }
}

private struct SessionRing: View {
    let progress: Double
    let tint: Color

    var body: some View {
        ZStack {
            Circle().stroke(tint.opacity(0.4), lineWidth: 3.5)
            Circle()
                .trim(from: 0, to: max(0.001, progress))
                .stroke(tint, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
    }
}

private struct LockScreenSessionView: View {
    let state: StudySessionAttributes.ContentState

    var body: some View {
        let tint = state.isReview ? Color.teal : (state.currentTrack?.activityTint ?? .green)
        HStack(spacing: 14) {
            ZStack {
                SessionRing(progress: state.progress, tint: tint)
                Text("\(Int((state.progress * 100).rounded()))%")
                    .font(.caption2.weight(.bold).monospacedDigit())
                    .foregroundStyle(.white)
            }
            .frame(width: 52, height: 52)

            VStack(alignment: .leading, spacing: 3) {
                Text(state.isComplete ? "Coding Academy · done for today" : "Coding Academy · \(state.isReview ? "Review" : state.currentLabel)")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.7))
                Text(state.currentTitle ?? "Today's goal is done. \(state.streak)-day streak!")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .lineLimit(2)
                Text("\(state.doneItems) of \(state.totalItems) items · \(state.remainingMinutes) min left")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.7))
                    .monospacedDigit()
            }
            Spacer(minLength: 0)
            RemainingText(state: state)
                .font(.title2.weight(.semibold).monospacedDigit())
                .foregroundStyle(.white)
                .frame(maxWidth: 80, alignment: .trailing)
        }
    }
}
#endif
