import Foundation
import MarkdownCore
import Observation
import StudyCore
import SwiftData
import SwiftUI
#if canImport(WidgetKit)
import WidgetKit
#endif

/// App state: the content, what has been studied, and the derived plan, streak and forecasts.
@MainActor
@Observable
final class StudyStore {
    private(set) var isLoaded = false
    private(set) var catalog = Catalog.empty
    private(set) var manifest = ContentManifest.empty
    private(set) var contents: [Track: TrackContent] = [:]

    private(set) var log = StudyLog(events: [])
    private(set) var today = Day.today()
    private(set) var todayPlan = DayPlan(day: .today(), items: [], extras: [])
    private(set) var streak = 0
    private(set) var bestStreak = 0
    private(set) var forecasts: [Track: TrackForecast] = [:]
    /// Key-definition cards from every subject's lectures, in manifest and study order.
    private(set) var allFlashcards: [Flashcard] = []
    /// Questions with model answers from every subject's interview guide.
    private(set) var allInterviewQuestions: [InterviewQuestion] = []
    /// Term links, concept graphs and the search index, built after the content loads.
    private(set) var aids = LearningAids()

    /// Practice covers the current subject, or every subject when this is on.
    var practiceAllSubjects = UserDefaults.standard.bool(forKey: "practice.allSubjects") {
        didSet { UserDefaults.standard.set(practiceAllSubjects, forKey: "practice.allSubjects") }
    }

    let preferences: Preferences
    private var modelContext: ModelContext?
    private var events: [StudyEvent] = []
    private var recalls: [RecallEvent] = []

    init(preferences: Preferences) {
        self.preferences = preferences
    }

    var planner: Planner { Planner(catalog: catalog, settings: preferences.plan) }

    func load() async {
        guard !isLoaded else { return }
        let loaded = await ContentLoader.load()
        manifest = loaded.manifest
        contents = loaded.contents
        catalog = Catalog(tracks: manifest.languages.flatMap(\.trackList).compactMap { contents[$0]?.catalog })
        // A language removed from the content falls back to the first one.
        if manifest.language(preferences.plan.language) == nil, let first = manifest.languages.first {
            preferences.plan.language = first.id
        }
        let tracks = manifest.languages.flatMap(\.trackList)
        allFlashcards = tracks.filter { $0.kind.isScheduled }.flatMap { contents[$0]?.flashcards ?? [] }
        allInterviewQuestions = tracks.filter { $0.kind == .interview }.flatMap { contents[$0]?.interviewQuestions ?? [] }
        OfflinePack.shared.configure(urls: tracks.flatMap { contents[$0]?.referencedDocuments ?? [] })
        isLoaded = true
        refresh()
        let contents = contents, manifest = manifest
        aids = await Task.detached(priority: .userInitiated) { LearningAids.build(contents, manifest: manifest) }.value
        SpotlightIndexer.index(catalog: catalog, manifest: manifest, contents: contents)
    }

    // MARK: Languages

    /// The language the daily plan is for.
    var language: LanguageInfo? {
        manifest.language(preferences.plan.language) ?? manifest.languages.first
    }

    var languages: [LanguageInfo] { manifest.languages }

    /// Subjects, grouped by category for pickers.
    var subjectGroups: [SubjectGroup] { manifest.groups }

    func language(of track: Track) -> LanguageInfo? { manifest.language(track.language) }

    /// The current language's tracks that have content.
    var currentTracks: [Track] {
        (language?.trackList ?? []).filter { contents[$0] != nil }
    }

    func track(_ kind: TrackKind) -> Track? { currentTracks.first { $0.kind == kind } }

    /// "Rust from Zero", or the kind's title when the manifest has none.
    func title(of track: Track) -> String {
        language(of: track)?.file(for: track.kind)?.title ?? track.kind.title
    }

    func selectLanguage(_ id: String) {
        guard manifest.language(id) != nil, preferences.plan.language != id else { return }
        preferences.plan.language = id
    }

    func attach(_ context: ModelContext) {
        modelContext = context
    }

    /// Called whenever the stored records change, including changes synced from other devices.
    func update(records: [StudyRecord]) {
        events = records.map(\.event)
        refresh()
    }

    /// Called whenever the stored grades change.
    func update(recalls records: [RecallRecord]) {
        recalls = records.map(\.event)
        refresh()
    }

    /// Picks up a new calendar day.
    func checkDay() {
        let now = Day.today()
        if now != today { refresh() }
    }

    func refresh() {
        today = Day.today()
        log = StudyLog(events: events, recalls: recalls)
        guard isLoaded else { return }
        let planner = planner
        todayPlan = planner.plan(for: today, log: log)
        streak = planner.streak(on: today, log: log)
        bestStreak = max(streak, planner.bestStreak(through: today, log: log))
        forecasts = Dictionary(uniqueKeysWithValues: catalog.tracks.map {
            ($0.track, planner.forecast(for: $0.track, today: today, log: log))
        })
        publish(planner)
    }

    /// Writes the widget snapshot and reschedules reminders.
    private func publish(_ planner: Planner) {
        let languageName = language?.name ?? "Coding"
        let snapshot = planner.snapshot(today: today, days: 14, log: log, languageName: languageName)
        try? SharedStore.write(snapshot)
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
        StudySession.shared.sync()
        let enabled = preferences.remindersEnabled
        let minute = preferences.reminderMinute
        Task { await Reminders.reschedule(snapshot, enabled: enabled, minuteOfDay: minute) }
    }

    // MARK: Queries

    func content(for track: Track) -> TrackContent? { contents[track] }

    /// A unit's blocks with glossary terms linked, or its plain blocks until the links are ready.
    func blocks(of unit: StudyUnit) -> [MarkdownBlock] {
        aids.linkedBlocks[unit.id] ?? contents[unit.track].map { Array($0.blocks(of: unit)) } ?? []
    }

    func card(_ id: String) -> Flashcard? { aids.card(id) }

    func mastery(_ unitID: String) -> Mastery { log.mastery(of: unitID) }

    /// Earlier lectures this one builds on, strongest first.
    func prerequisites(of unitID: String) -> [ConceptGraph.Link] { aids.graph(for: unitID)?.prerequisites[unitID] ?? [] }

    /// Later lectures that build on this one, strongest first.
    func dependents(of unitID: String) -> [ConceptGraph.Link] { aids.graph(for: unitID)?.dependents[unitID] ?? [] }

    func isLearned(_ unitID: String) -> Bool { log.isLearned(unitID) }

    func learnedDay(_ unitID: String) -> Day? { log.learnedDay[unitID] }

    func reviewCount(_ unitID: String) -> Int { log.reviewDays[unitID]?.count ?? 0 }

    func isReviewedToday(_ unitID: String) -> Bool { log.reviewDays[unitID]?.contains(today) ?? false }

    func isPlannedToday(_ unitID: String) -> Bool { todayPlan.items.contains { $0.unitID == unitID } }

    /// The planned review for this unit today, if there is one.
    func plannedReview(_ unitID: String) -> PlanItem? {
        todayPlan.items.first { $0.unitID == unitID && $0.kind == .review }
    }

    func isDone(_ item: PlanItem) -> Bool {
        switch item.kind {
        case .learn: isLearned(item.unitID)
        case .review: isReviewedToday(item.unitID)
        }
    }

    /// Today's grade for a unit from one source, such as its answers or a review.
    func todayGrade(_ itemID: String, source: RecallSource) -> RecallGrade? {
        let today = today
        return recalls.last { $0.itemID == itemID && $0.source == source && Day($0.date) == today }?.grade
    }

    /// When a unit is due for review next, for display. Nil when it isn't scheduled.
    func nextReviewDay(_ unitID: String) -> Day? {
        guard let unit = catalog.unit(unitID) else { return nil }
        return log.reviewState(of: unit, before: today.adding(1))?.dueDay(intervals: Planner.reviewIntervals)
    }

    // MARK: Practice

    /// The subject practice covers, or nil for all subjects.
    var practiceLanguage: LanguageInfo? { practiceAllSubjects ? nil : language }

    /// "Rust", or "All Subjects".
    var practiceScopeName: String { practiceLanguage?.name ?? "All Subjects" }

    func isInPracticeScope(_ unitID: String) -> Bool {
        guard let language = practiceLanguage else { return true }
        return Track(unitID: unitID)?.language == language.id
    }

    /// Cards of the subjects in practice scope.
    var flashcards: [Flashcard] { allFlashcards.filter { isInPracticeScope($0.unitID) } }

    /// Interview questions of the subjects in practice scope.
    var interviewQuestions: [InterviewQuestion] { allInterviewQuestions.filter { isInPracticeScope($0.unitID) } }

    var cardScheduler: CardScheduler { CardScheduler() }

    /// Cards waiting today: due again, and new ones from lectures you've studied.
    var cardCounts: (due: Int, new: Int) { cardScheduler.dueCount(from: flashcards, on: today, log: log) }

    func exercises(in unitID: String) -> [Exercise] {
        catalog.unit(unitID).flatMap { contents[$0.track]?.exercises.exercises(in: unitID) } ?? []
    }

    /// Exercises from lectures you've studied, in study order.
    var studiedExercises: [Exercise] {
        let scope = practiceLanguage?.id
        return catalog.tracks.filter { scope == nil || $0.track.language == scope }.flatMap { track in
            track.studyUnits.filter { isLearned($0.id) }.flatMap { exercises(in: $0.id) }
        }
    }

    func groupProgress(_ group: UnitGroup) -> (done: Int, total: Int) {
        let units = group.unitIDs.compactMap { catalog.unit($0) }.filter { !$0.isReference }
        return (units.filter { isLearned($0.id) }.count, units.count)
    }

    /// The next unit to study in a track, in order.
    func nextUnit(in track: Track) -> StudyUnit? {
        catalog[track].studyUnits.first { !isLearned($0.id) }
    }

    func history(days: Int) -> [DaySummary] {
        guard isLoaded else { return [] }
        return planner.history(from: today.adding(-(days - 1)), through: today, log: log)
    }

    // MARK: Changes

    func markLearned(_ unitID: String) {
        guard !isLearned(unitID) else { return }
        insert(StudyRecord(unitID: unitID, kind: .learn))
    }

    func markReviewed(_ unitID: String) {
        guard !isReviewedToday(unitID) else { return }
        insert(StudyRecord(unitID: unitID, kind: .review))
    }

    /// Removes the "studied" mark (and the unit's reviews, which depend on it).
    func unmarkLearned(_ unitID: String) {
        delete { $0.unitID == unitID }
    }

    func unmarkReviewedToday(_ unitID: String) {
        let today = today
        delete { $0.unitID == unitID && $0.kind == .review && Day($0.date) == today }
    }

    func toggle(_ item: PlanItem) {
        switch (item.kind, isDone(item)) {
        case (.learn, false): markLearned(item.unitID)
        case (.learn, true): unmarkLearned(item.unitID)
        case (.review, false): markReviewed(item.unitID)
        case (.review, true): unmarkReviewedToday(item.unitID)
        }
    }

    func resetAllProgress() {
        delete { _ in true }
        deleteRecalls { _ in true }
    }

    // MARK: Grades

    /// Records how well you recalled a unit (its answers or a review). Grading again today
    /// replaces today's grade from the same source. Grading also marks the unit studied, and a
    /// review planned for today as done.
    func gradeUnit(_ unitID: String, _ grade: RecallGrade, source: RecallSource) {
        let today = today
        deleteRecalls { $0.itemID == unitID && $0.sourceRaw == source.rawValue && Day($0.date) == today }
        record(RecallEvent(itemID: unitID, unitID: unitID, source: source, grade: grade, date: .now))
        if !isLearned(unitID) { markLearned(unitID) }
        if plannedReview(unitID) != nil || source == .review { markReviewed(unitID) }
    }

    /// Removes today's grade for a unit from one source.
    func clearGrade(_ unitID: String, source: RecallSource) {
        let today = today
        deleteRecalls { $0.itemID == unitID && $0.sourceRaw == source.rawValue && Day($0.date) == today }
    }

    /// How many flashcard grades are recorded in practice scope (used by the reset confirmation).
    var cardGradeCount: Int { recalls.filter { $0.source == .card && isInPracticeScope($0.unitID) }.count }

    /// Forgets the flashcard grades in practice scope: those cards become new again. Lecture
    /// schedules are untouched.
    func resetCardProgress() {
        let prefix = practiceLanguage.map { $0.id + "/" } ?? ""
        deleteRecalls { $0.sourceRaw == RecallSource.card.rawValue && $0.unitID.hasPrefix(prefix) }
    }

    /// Records a grade for a card, exercise or interview question.
    func gradeItem(_ itemID: String, unitID: String, _ grade: RecallGrade, source: RecallSource) {
        record(RecallEvent(itemID: itemID, unitID: unitID, source: source, grade: grade, date: .now))
    }

    private func record(_ event: RecallEvent) {
        guard let modelContext else { return }
        modelContext.insert(RecallRecord(event))
        try? modelContext.save()
        recalls.append(event)
        refresh()
    }

    private func deleteRecalls(where predicate: (RecallRecord) -> Bool) {
        guard let modelContext, let records = try? modelContext.fetch(FetchDescriptor<RecallRecord>()) else { return }
        let doomed = records.filter(predicate)
        guard !doomed.isEmpty else { return }
        doomed.forEach(modelContext.delete)
        try? modelContext.save()
        recalls = records.filter { !doomed.contains($0) }.map(\.event)
        refresh()
    }

    private func insert(_ record: StudyRecord) {
        guard let modelContext else { return }
        modelContext.insert(record)
        try? modelContext.save()
        // Update immediately; the @Query refresh follows.
        events.append(record.event)
        refresh()
    }

    private func delete(where predicate: (StudyRecord) -> Bool) {
        guard let modelContext, let records = try? modelContext.fetch(FetchDescriptor<StudyRecord>()) else { return }
        let doomed = records.filter(predicate)
        guard !doomed.isEmpty else { return }
        doomed.forEach(modelContext.delete)
        try? modelContext.save()
        events = records.filter { !doomed.contains($0) }.map(\.event)
        refresh()
    }
}
