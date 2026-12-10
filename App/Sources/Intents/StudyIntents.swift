import AppIntents
import Foundation
import Observation
import StudyCore

/// Hands `codingacademy://` links from App Intents to the window, which opens them like links
/// from the widget. Intents that open the app run in its process, so this is shared state.
@MainActor
@Observable
final class IntentRouter {
    static let shared = IntentRouter()
    /// The link to open next; `RootView` clears it once handled.
    var pending: URL?

    func open(_ string: String) {
        pending = URL(string: string)
    }
}

/// Opens the first unfinished item of today's plan.
struct StartSessionIntent: AppIntent {
    static let title: LocalizedStringResource = "Start Today's Session"
    static let description = IntentDescription("Opens the next lesson or review in today's study plan.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        IntentRouter.shared.open("codingacademy://next")
        StudySession.shared.startFromIntent()
        return .result()
    }
}

/// The practice sessions, as a Shortcuts parameter.
enum PracticeKind: String, AppEnum {
    case cards, interview, exercises

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Practice"
    static let caseDisplayRepresentations: [PracticeKind: DisplayRepresentation] = [
        .cards: DisplayRepresentation(title: "Flashcards", image: .init(systemName: "rectangle.on.rectangle.angled")),
        .interview: DisplayRepresentation(title: "Mock Interview", image: .init(systemName: "person.wave.2")),
        .exercises: DisplayRepresentation(title: "Exercises", image: .init(systemName: "checklist")),
    ]
}

/// "Quiz me": opens flashcards, a mock interview or exercises.
struct PracticeIntent: AppIntent {
    static let title: LocalizedStringResource = "Quiz Me"
    static let description = IntentDescription("Starts a flashcard, mock-interview or exercise session for the subject you're studying.")
    static let openAppWhenRun = true

    @Parameter(title: "Practice", default: .cards)
    var kind: PracticeKind

    static var parameterSummary: some ParameterSummary {
        Summary("Practice with \(\.$kind)")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        IntentRouter.shared.open("codingacademy://practice/\(kind.rawValue)")
        return .result()
    }
}

/// Says how today is going, without opening the app.
struct TodayProgressIntent: AppIntent {
    static let title: LocalizedStringResource = "Today's Study Progress"
    static let description = IntentDescription("Tells you how much of today's study plan is done.")

    func perform() async throws -> some IntentResult & ProvidesDialog & ReturnsValue<Int> {
        guard let snapshot = SharedStore.read(), let today = snapshot.entry(for: .today()) else {
            return .result(value: 0, dialog: "Open Coding Academy once to set up today's plan.")
        }
        let percent = Int((today.progress * 100).rounded())
        let done = today.items.filter(\.isDone).count
        let streak = today.streak == 1 ? "a 1-day streak" : "a \(today.streak)-day streak"
        let message: String
        if today.isComplete {
            message = "Today's goal is done: \(done) of \(today.items.count) items. You're on \(streak)."
        } else if let next = today.items.first(where: { !$0.isDone }) {
            message = "You're \(percent)% through today's plan, \(today.doneMinutes) of \(today.plannedMinutes) minutes. Next up: \(next.title)."
        } else {
            message = "Nothing is planned for today."
        }
        return .result(value: percent, dialog: IntentDialog(stringLiteral: message))
    }
}

struct StudyShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: StartSessionIntent(),
                    phrases: ["Start studying in \(.applicationName)",
                              "Start today's session in \(.applicationName)",
                              "Study with \(.applicationName)"],
                    shortTitle: "Start Session", systemImageName: "play.fill")
        AppShortcut(intent: PracticeIntent(),
                    phrases: ["Quiz me in \(.applicationName)",
                              "Practice \(\.$kind) in \(.applicationName)",
                              "Start \(\.$kind) in \(.applicationName)"],
                    shortTitle: "Quiz Me", systemImageName: "rectangle.on.rectangle.angled")
        AppShortcut(intent: TodayProgressIntent(),
                    phrases: ["How's my studying going in \(.applicationName)",
                              "Today's progress in \(.applicationName)"],
                    shortTitle: "Today's Progress", systemImageName: "chart.pie")
    }
}
