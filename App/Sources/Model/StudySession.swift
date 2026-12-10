import Foundation
import Observation
import StudyCore
#if canImport(ActivityKit) && os(iOS)
import ActivityKit
#endif

/// A study session shown as a Live Activity on iPhone: the current lesson, items done and
/// minutes left, kept up to date as you work through today's plan. Other platforms have no
/// Live Activities, so there `isAvailable` is false and nothing happens.
@MainActor
@Observable
final class StudySession {
    static let shared = StudySession()

    weak var store: StudyStore?
    private(set) var isActive = false
    /// A shortcut asked to start before the content was loaded.
    private var startWhenReady = false

    #if canImport(ActivityKit) && os(iOS)
    private var activity: Activity<StudySessionAttributes>?
    #endif

    var isAvailable: Bool {
        #if canImport(ActivityKit) && os(iOS)
        ActivityAuthorizationInfo().areActivitiesEnabled
        #else
        false
        #endif
    }

    func startFromIntent() {
        if store?.isLoaded == true { start() } else { startWhenReady = true }
    }

    func start() {
        #if canImport(ActivityKit) && os(iOS)
        guard let state = contentState() else { return }
        // Pick up a session left over from an earlier launch instead of starting a second one.
        activity = activity ?? Activity<StudySessionAttributes>.activities.first
        if let activity {
            Self.update(activity.id, state)
        } else {
            do {
                activity = try Activity.request(attributes: StudySessionAttributes(startedAt: .now),
                                                content: ActivityContent(state: state, staleDate: nil))
            } catch {
                return
            }
        }
        isActive = true
        #endif
    }

    func end() {
        #if canImport(ActivityKit) && os(iOS)
        let state = contentState()
        Task.detached {
            for activity in Activity<StudySessionAttributes>.activities {
                await activity.end(state.map { ActivityContent(state: $0, staleDate: nil) }, dismissalPolicy: .immediate)
            }
        }
        activity = nil
        isActive = false
        #endif
    }

    /// Called after every change to the plan or progress.
    func sync() {
        #if canImport(ActivityKit) && os(iOS)
        if startWhenReady, store?.isLoaded == true {
            startWhenReady = false
            start()
            return
        }
        if activity == nil, let running = Activity<StudySessionAttributes>.activities.first {
            activity = running
        }
        guard let activity, let state = contentState() else { return }
        isActive = activity.activityState == .active
        guard isActive else { self.activity = nil; return }
        if state.isComplete {
            // Leave the finished session on the Lock Screen for a while.
            let id = activity.id
            Task.detached {
                guard let activity = Activity<StudySessionAttributes>.activities.first(where: { $0.id == id }) else { return }
                await activity.end(ActivityContent(state: state, staleDate: nil),
                                   dismissalPolicy: .after(.now.addingTimeInterval(30 * 60)))
            }
        } else {
            Self.update(activity.id, state)
        }
        if state.isComplete {
            self.activity = nil
            isActive = false
        }
        #endif
    }

    #if canImport(ActivityKit) && os(iOS)
    /// Activities aren't Sendable, so the update looks its activity up by ID off the main actor.
    private nonisolated static func update(_ id: String, _ state: StudySessionAttributes.ContentState) {
        Task.detached {
            guard let activity = Activity<StudySessionAttributes>.activities.first(where: { $0.id == id }) else { return }
            await activity.update(ActivityContent(state: state, staleDate: nil))
        }
    }

    private func contentState() -> StudySessionAttributes.ContentState? {
        guard let store, store.isLoaded else { return nil }
        let plan = store.todayPlan
        let next = plan.items.first { !store.isDone($0) }
        let unit = next.flatMap { store.catalog.unit($0.unitID) }
        let remaining = max(0, plan.plannedMinutes - plan.doneMinutes)
        return StudySessionAttributes.ContentState(
            currentTitle: unit?.title, currentLabel: unit?.label ?? "", currentTrack: unit?.track,
            isReview: next?.kind == .review, doneItems: plan.doneCount, totalItems: plan.items.count,
            doneMinutes: plan.doneMinutes, plannedMinutes: plan.plannedMinutes,
            estimatedEnd: .now.addingTimeInterval(TimeInterval(remaining * 60)), streak: store.streak)
    }
    #endif
}
