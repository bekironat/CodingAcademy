#if canImport(ActivityKit) && os(iOS)
import ActivityKit
import Foundation

/// The study-session Live Activity, shared by the app (which starts and updates it) and the
/// widget extension (which draws it on the Lock Screen and in the Dynamic Island).
public struct StudySessionAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable, Sendable {
        /// What to study now, or nil when today's plan is done.
        public var currentTitle: String?
        public var currentLabel: String
        public var currentTrack: Track?
        public var isReview: Bool
        public var doneItems: Int
        public var totalItems: Int
        public var doneMinutes: Int
        public var plannedMinutes: Int
        /// When the rest of the plan would be done at the planned pace.
        public var estimatedEnd: Date
        public var streak: Int

        public init(currentTitle: String?, currentLabel: String, currentTrack: Track?, isReview: Bool,
                    doneItems: Int, totalItems: Int, doneMinutes: Int, plannedMinutes: Int,
                    estimatedEnd: Date, streak: Int) {
            self.currentTitle = currentTitle
            self.currentLabel = currentLabel
            self.currentTrack = currentTrack
            self.isReview = isReview
            self.doneItems = doneItems
            self.totalItems = totalItems
            self.doneMinutes = doneMinutes
            self.plannedMinutes = plannedMinutes
            self.estimatedEnd = estimatedEnd
            self.streak = streak
        }

        public var remainingMinutes: Int { max(0, plannedMinutes - doneMinutes) }
        public var progress: Double { plannedMinutes == 0 ? 1 : min(1, Double(doneMinutes) / Double(plannedMinutes)) }
        public var isComplete: Bool { currentTitle == nil }
    }

    /// When the session started.
    public var startedAt: Date

    public init(startedAt: Date) {
        self.startedAt = startedAt
    }
}
#endif
