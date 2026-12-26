import CoreSpotlight
import StudyCore
import SwiftData
import SwiftUI

@main
struct CodingAcademyApp: App {
    @State private var preferences: Preferences
    @State private var store: StudyStore
    private let container = Persistence.makeContainer()

    init() {
        let preferences = Preferences()
        _preferences = State(initialValue: preferences)
        _store = State(initialValue: StudyStore(preferences: preferences))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(preferences)
                .task { await preferences.observeCloudChanges() }
        }
        .modelContainer(container)
        #if os(macOS)
        .defaultSize(width: 1100, height: 760)
        .commands {
            LessonCommands()
            SubjectCommands(store: store)
            CommandGroup(after: .toolbar) {
                Button("Larger Text") { preferences.increaseText() }.keyboardShortcut("+", modifiers: .command)
                Button("Smaller Text") { preferences.decreaseText() }.keyboardShortcut("-", modifiers: .command)
            }
        }
        #endif
    }
}

enum AppTab: String, Hashable {
    case today, learn, courses, practice, progress, settings, search
}

/// A unit opened for reading. `review` opens it as today's spaced review.
struct UnitRoute: Hashable, Identifiable {
    var unitID: String
    var review = false
    /// A top-level block to scroll to when the unit opens, such as a search match.
    var blockIndex: Int?
    var id: String { "\(unitID)|\(review)|\(blockIndex ?? -1)" }
}

/// A Markdown document on the web, such as a reference a lesson links to.
/// `url` is the raw Markdown file; `fragment` is the section to open at, if any.
struct RemoteDocumentRoute: Hashable {
    var url: URL
    var fragment: String?
    /// Where else to look if `url` doesn't exist (404), in order. Used for DocC `doc:` links,
    /// whose target may be in another folder of the catalog.
    var alternatives: [URL] = []
}

/// Anything a tab's navigation stack can show on top of its list.
enum AppRoute: Hashable {
    case track(Track)
    case unit(UnitRoute)
    case document(RemoteDocumentRoute)
    case practice(PracticeMode)
    case settings
    case conceptMap
    case skills
    case course(String)
    /// News for one subject, or for all of them.
    case news(String?)

    var unit: UnitRoute? {
        if case .unit(let route) = self { route } else { nil }
    }
}

struct RootView: View {
    @Environment(StudyStore.self) private var store
    @Environment(Preferences.self) private var preferences
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Query private var records: [StudyRecord]
    @Query private var recalls: [RecallRecord]

    @State private var tab: AppTab = .today
    @State private var todayPath: [AppRoute] = []
    @State private var learnPath: [AppRoute] = []
    @State private var coursesPath: [AppRoute] = []
    @State private var practicePath: [AppRoute] = []
    @State private var progressPath: [AppRoute] = []
    @State private var searchPath: [AppRoute] = []

    var body: some View {
        Group {
            if store.isLoaded {
                tabs
                    .overlay { CelebrationOverlay() }
            } else {
                ProgressView("Preparing your study plan…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .task {
            store.attach(modelContext)
            StudySession.shared.store = store
            store.update(records: records)
            store.update(recalls: recalls)
            await store.load()
            ContentUpdater.shared.reloadContent = { [store] in await store.reloadContent() }
            await ContentUpdater.shared.checkIfDue(manifest: store.manifest)
            await NewsStore.shared.refresh(store.languages.map(\.id))
        }
        .onChange(of: records) { _, newValue in store.update(records: newValue) }
        .onChange(of: recalls) { _, newValue in store.update(recalls: newValue) }
        .onChange(of: preferences.plan) { _, _ in store.refresh() }
        .onChange(of: preferences.courses) { _, _ in store.refresh() }
        .onChange(of: preferences.remindersEnabled) { _, _ in store.refresh() }
        .onChange(of: preferences.reminderMinute) { _, _ in store.refresh() }
        .onChange(of: preferences.streakReminderEnabled) { _, _ in store.refresh() }
        .onChange(of: preferences.streakReminderMinute) { _, _ in store.refresh() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                store.checkDay()
                if store.isLoaded {
                    Task {
                        await ContentUpdater.shared.checkIfDue(manifest: store.manifest)
                        await NewsStore.shared.refresh(store.languages.map(\.id))
                    }
                }
            }
        }
        .task {
            for await _ in NotificationCenter.default.notifications(named: .NSCalendarDayChanged) {
                store.checkDay()
            }
        }
        .onOpenURL(perform: handle)
        .onContinueUserActivity(CSSearchableItemActionType) { activity in
            // A section picked in Spotlight.
            guard let unitID = activity.userInfo?[CSSearchableItemActivityIdentifier] as? String,
                  let url = URL(string: "codingacademy://unit/\(unitID)") else { return }
            if store.isLoaded { handle(url) } else { IntentRouter.shared.pending = url }
        }
        .onChange(of: IntentRouter.shared.pending, initial: true) { _, url in
            guard let url, store.isLoaded else { return }
            IntentRouter.shared.pending = nil
            handle(url)
        }
        .onChange(of: store.isLoaded) { _, loaded in
            // A shortcut that launched the app waits for the content.
            if loaded, let url = IntentRouter.shared.pending {
                IntentRouter.shared.pending = nil
                handle(url)
            }
        }
    }

    private var tabs: some View {
        TabView(selection: $tab) {
            Tab("Today", systemImage: "sun.max", value: AppTab.today) {
                NavigationStack(path: $todayPath) {
                    TodayView(onSelectTab: { tab = $0 })
                        .unitDestinations(path: $todayPath)
                }
            }
            Tab("Learn", systemImage: "books.vertical", value: AppTab.learn) {
                NavigationStack(path: $learnPath) {
                    LearnView().unitDestinations(path: $learnPath)
                }
            }
            Tab("Courses", systemImage: "map", value: AppTab.courses) {
                NavigationStack(path: $coursesPath) {
                    CoursesView().unitDestinations(path: $coursesPath)
                }
            }
            // On iPhone, Practice is a section of Today and Settings opens from Today's toolbar, so
            // the tab bar keeps to four items and nothing moves under "More".
            #if os(macOS)
            Tab("Practice", systemImage: "rectangle.on.rectangle.angled", value: AppTab.practice) {
                NavigationStack(path: $practicePath) {
                    PracticeView().unitDestinations(path: $practicePath)
                }
            }
            #endif
            Tab("Progress", systemImage: "chart.bar.xaxis", value: AppTab.progress) {
                NavigationStack(path: $progressPath) {
                    StatsView().unitDestinations(path: $progressPath)
                }
            }
            #if os(macOS)
            Tab("Settings", systemImage: "gearshape", value: AppTab.settings) {
                NavigationStack { SettingsView() }
            }
            #endif
            Tab(value: AppTab.search, role: .search) {
                NavigationStack(path: $searchPath) {
                    SearchView().unitDestinations(path: $searchPath)
                }
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        // One stepper per window, for the Mac's Lesson menu (see LessonCommands).
        .focusedSceneValue(\.lessonStepper, lessonStepper)
    }

    /// The navigation path of the tab that is showing, if that tab can open lessons.
    private var currentPath: Binding<[AppRoute]>? {
        switch tab {
        case .today: $todayPath
        case .learn: $learnPath
        case .courses: $coursesPath
        case .practice: $practicePath
        case .progress: $progressPath
        case .search: $searchPath
        case .settings: nil
        }
    }

    /// Previous / Next for the lesson open in the current tab, or nil when no lesson is on top.
    private var lessonStepper: LessonStepper? {
        guard let path = currentPath, let route = path.wrappedValue.last?.unit else { return nil }
        return LessonStepper(
            previous: store.catalog.unit(before: route.unitID).map { UnitRoute(unitID: $0.id) },
            next: store.catalog.unit(after: route.unitID).map { UnitRoute(unitID: $0.id) },
            navigator: UnitNavigator(path: path))
    }

    /// `codingacademy://today`, `codingacademy://unit/<language>/<track>/<id>` (from the widget and
    /// reminders), `codingacademy://next` (the first unfinished item of today's plan, from Shortcuts
    /// and the Live Activity) and `codingacademy://practice/<cards|interview|exercises>` (from Shortcuts).
    private func handle(_ url: URL) {
        guard url.scheme == "codingacademy" else { return }
        if url.host() == "practice" {
            let mode = url.pathComponents.dropFirst().first.flatMap(PracticeMode.init(rawValue:))
            #if os(macOS)
            tab = .practice
            practicePath = mode.map { [.practice($0)] } ?? []
            #else
            tab = .today
            todayPath = mode.map { [.practice($0)] } ?? []
            #endif
            return
        }
        tab = .today
        if url.host() == "next" {
            if let item = store.todayPlan.items.first(where: { !store.isDone($0) }) {
                todayPath = [.unit(UnitRoute(unitID: item.unitID, review: item.kind == .review))]
            } else {
                todayPath = []
            }
        } else if url.host() == "unit" {
            let unitID = url.pathComponents.dropFirst().joined(separator: "/")
            if store.catalog.unit(unitID) != nil {
                todayPath = [.unit(UnitRoute(unitID: unitID, review: store.plannedReview(unitID) != nil))]
            }
        } else {
            todayPath = []
        }
    }
}

/// Moves between units inside one tab's navigation stack.
///
/// Every reader in a tab edits that tab's path instead of presenting its own destinations. A
/// nested `navigationDestination(item:)` per reader is unreliable on macOS: Back skipped
/// screens, and each Previous / Next press stacked another reader on top of the last.
struct UnitNavigator {
    var path: Binding<[AppRoute]>?

    /// Opens a unit on top of the current screen (links inside the text). Back returns here.
    @MainActor func push(_ route: UnitRoute) {
        path?.wrappedValue.append(.unit(route))
    }

    /// Opens any screen of the tab's stack, such as a course.
    @MainActor func push(route: AppRoute) {
        path?.wrappedValue.append(route)
    }

    /// Opens a track's list of units.
    @MainActor func push(_ track: Track) {
        path?.wrappedValue.append(.track(track))
    }

    /// Opens a web Markdown document on top of the current screen. Back returns here.
    @MainActor func push(_ route: RemoteDocumentRoute) {
        path?.wrappedValue.append(.document(route))
    }

    /// Swaps the current unit for another (Previous / Next), so Back still returns to the list.
    @MainActor func replace(with route: UnitRoute) {
        guard let path else { return }
        if path.wrappedValue.isEmpty {
            path.wrappedValue = [.unit(route)]
        } else {
            path.wrappedValue[path.wrappedValue.count - 1] = .unit(route)
        }
    }
}

extension EnvironmentValues {
    @Entry var unitNavigator = UnitNavigator()
}

extension View {
    func unitDestinations(path: Binding<[AppRoute]>) -> some View {
        // Set on each destination: pushed screens don't inherit environment values that are
        // set on the stack's root view.
        navigationDestination(for: AppRoute.self) { route in
            Group {
                switch route {
                case .track(let track): TrackView(track: track)
                case .unit(let unit): UnitReaderView(route: unit)
                case .document(let document): RemoteDocumentView(route: document)
                case .practice(let mode): PracticeSessionView(mode: mode)
                case .settings: SettingsView()
                case .conceptMap: ConceptMapView()
                case .skills: SkillsView()
                case .course(let id): CourseDetailView(courseID: id)
                case .news(let subject): NewsView(subject: subject)
                }
            }
            .environment(\.unitNavigator, UnitNavigator(path: path))
        }
        .environment(\.unitNavigator, UnitNavigator(path: path))
    }
}

/// What the Mac's Lesson menu needs to step through lessons in the current tab.
struct LessonStepper {
    var previous: UnitRoute?
    var next: UnitRoute?
    var navigator: UnitNavigator
}

extension FocusedValues {
    @Entry var lessonStepper: LessonStepper?
}

/// Previous / Next Lesson in the menu bar, with ⌥⌘← / ⌥⌘→.
///
/// The shortcuts live here, once per window, rather than on each reader's toolbar buttons:
/// after Next replaces a reader, the old one can still be in the view tree for a moment, and
/// its shortcut fired as well, so one ⌥⌘← moved back two lessons.
struct LessonCommands: Commands {
    @FocusedValue(\.lessonStepper) private var stepper

    var body: some Commands {
        CommandMenu("Lesson") {
            Button("Previous Lesson") {
                if let stepper, let route = stepper.previous { stepper.navigator.replace(with: route) }
            }
            .keyboardShortcut(.leftArrow, modifiers: [.command, .option])
            .disabled(stepper?.previous == nil)

            Button("Next Lesson") {
                if let stepper, let route = stepper.next { stepper.navigator.replace(with: route) }
            }
            .keyboardShortcut(.rightArrow, modifiers: [.command, .option])
            .disabled(stepper?.next == nil)
        }
    }
}
