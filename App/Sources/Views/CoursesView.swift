import MarkdownCore
import MarkdownRendering
import StudyCore
import SwiftUI

// MARK: - Styling

extension CourseGoal {
    var tint: Color {
        switch self {
        case .interview: .orange
        case .refresh: .teal
        case .switchLanguage: .purple
        case .systems: .indigo
        case .backend: .blue
        case .fundamentals: .green
        case .fillGaps: .pink
        }
    }
}

extension AreaResult {
    var tint: Color {
        switch self {
        case .new: .orange
        case .shaky: .yellow
        case .solid: .green
        }
    }

    var systemImage: String {
        switch self {
        case .new: "sparkles"
        case .shaky: "circle.lefthalf.filled"
        case .solid: "checkmark.seal.fill"
        }
    }

    var meaning: String {
        switch self {
        case .new: "All lessons in the path"
        case .shaky: "Harder half in the path, the rest optional"
        case .solid: "Optional quick reviews"
        }
    }
}

/// A row that opens a course in the current tab (a plain button on the Mac, like `UnitLink`).
struct CourseLink<Label: View>: View {
    let courseID: String
    @ViewBuilder var label: Label
    @Environment(\.unitNavigator) private var navigator

    var body: some View {
        #if os(macOS)
        Button {
            navigator.push(route: .course(courseID))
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
        NavigationLink(value: AppRoute.course(courseID)) { label }
        #endif
    }
}

/// "On track · done by 3 Mar", "About 5 days behind", "Finished".
func courseStatus(_ course: Course, _ forecast: CourseForecast?) -> (text: String, tint: Color) {
    guard let forecast else { return ("", .secondary) }
    if course.isPaused { return ("Paused", .secondary) }
    if forecast.isFinished { return ("Finished", .green) }
    guard let finish = forecast.finishDay else { return ("", .secondary) }
    let date = finish.formatted(.dateTime.day().month(.abbreviated))
    guard let behind = forecast.daysBehind else { return ("Done by \(date)", .secondary) }
    if behind <= 0 { return ("On track · done by \(date)", .green) }
    return ("About \(behind) day\(behind == 1 ? "" : "s") behind · done by \(date)", .orange)
}

// MARK: - Courses tab

struct CoursesView: View {
    @Environment(StudyStore.self) private var store
    @Environment(Preferences.self) private var preferences
    @State private var showingSetup = false

    var body: some View {
        List {
            if store.courses.isEmpty {
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Plan a course", systemImage: "map.fill")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(Color.accentColor)
                        Text("Tell us what you're aiming for, take a short placement quiz, and get a lesson path that fills your gaps. Topics you already know stay in the course as optional reviews.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text("Courses run alongside your daily plan, and you can have several at once: say, Swift systems programming, a CS interview and learning Rust.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 6)
                }
            } else {
                Section {
                    ForEach(store.courses) { course in
                        CourseLink(courseID: course.id) { CourseRow(course: course) }
                    }
                } header: {
                    Text("Your Courses")
                } footer: {
                    Text(timeNote)
                }
            }
            Section {
                Button {
                    showingSetup = true
                } label: {
                    Label("New Course", systemImage: "plus.circle.fill")
                }
                .disabled(store.placementBanks.isEmpty)
            }
        }
        .navigationTitle("Courses")
        .sheet(isPresented: $showingSetup) {
            CourseSetupView()
                .environment(store)
                .environment(preferences)
        }
    }

    private var timeNote: String {
        let courses = store.courseMinutes
        let plan = preferences.plan.dailyMinutes
        let total = courses + plan
        var note = "Active courses: \(formatMinutes(courses)) a day. With your daily plan (\(formatMinutes(plan))), that's \(formatMinutes(total)) a day in total."
        if total > 120 {
            note += " That's a lot for one day: consider pausing a course or lowering its minutes."
        }
        note += " Lessons shared between courses and the daily plan only need studying once."
        return note
    }
}

struct CourseRow: View {
    let course: Course
    @Environment(StudyStore.self) private var store

    var body: some View {
        let forecast = store.courseForecasts[course.id]
        let status = courseStatus(course, forecast)
        HStack(spacing: 14) {
            ZStack {
                ProgressRing(progress: forecast?.fraction ?? 0, lineWidth: 4, tint: course.request.goal.tint)
                Image(systemName: course.request.goal.systemImage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(course.request.goal.tint)
            }
            .frame(width: 42, height: 42)
            VStack(alignment: .leading, spacing: 2) {
                Text(course.title).font(.headline).foregroundStyle(.primary)
                Text(subjectNames(course)).font(.subheadline).foregroundStyle(.secondary)
                if let forecast {
                    Text("\(forecast.doneUnits) of \(forecast.totalUnits) lessons · \(formatMinutes(course.dailyMinutes)) a day")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                if !status.text.isEmpty {
                    Text(status.text).font(.caption.weight(.medium)).foregroundStyle(status.tint)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 4)
        .opacity(course.isPaused ? 0.6 : 1)
    }

    private func subjectNames(_ course: Course) -> String {
        course.request.subjects.compactMap { id in store.languages.first { $0.id == id }?.name }.joined(separator: " + ")
    }
}

// MARK: - Course detail

struct CourseDetailView: View {
    let courseID: String
    @Environment(StudyStore.self) private var store
    @Environment(Preferences.self) private var preferences
    @Environment(\.dismiss) private var dismiss
    @State private var showingRetake = false
    @State private var confirmingEnd = false
    @State private var showAllPath = false

    var body: some View {
        if let course = store.course(courseID) {
            content(course)
        } else {
            ContentUnavailableView("Course Ended", systemImage: "map", description: Text("This course was removed."))
        }
    }

    private func content(_ course: Course) -> some View {
        let forecast = store.courseForecasts[course.id]
        let plan = store.coursePlans[course.id]
        let tint = course.request.goal.tint
        return List {
            Section { header(course, forecast) }

            if let behind = forecast?.daysBehind, behind > 0, !course.isPaused {
                Section {
                    Text("At \(formatMinutes(course.dailyMinutes)) a day this course finishes about \(behind) day\(behind == 1 ? "" : "s") after your target date.")
                        .font(.subheadline)
                    Button("Add 15 Minutes a Day") {
                        var updated = course
                        updated.request.dailyMinutes += 15
                        store.saveCourse(updated)
                    }
                }
            }

            if let plan, !plan.items.isEmpty {
                Section {
                    ForEach(plan.items) { item in CoursePlanRow(item: item, tint: item.kind == .review ? .teal : tint) }
                } header: {
                    HStack {
                        Text("Today")
                        Spacer()
                        Text(formatMinutes(plan.plannedMinutes)).monospacedDigit()
                    }
                } footer: {
                    Text(plan.isComplete ? "Today's part of this course is done. Studying ahead is fine." : "Lessons you've already studied anywhere in the app are skipped.")
                }
            }

            pathSection(course, tint: tint)

            if !course.optional.isEmpty {
                Section {
                    DisclosureGroup("\(course.optional.count) lessons you already know") {
                        ForEach(course.optional, id: \.self) { id in unitRow(id, tint: .secondary) }
                    }
                } header: {
                    Text("Optional Reviews")
                } footer: {
                    Text("The quiz showed you know these. Skim them when you like; they never count toward a day's goal.")
                }
            }

            if !course.outcomes.isEmpty {
                Section("Placement Results") {
                    ForEach(course.outcomes, id: \.areaID) { outcome in AreaResultRow(outcome: outcome) }
                }
            }

            Section {
                Button(course.isPaused ? "Resume Course" : "Pause Course") {
                    store.setPaused(!course.isPaused, course: course.id)
                }
                Button("Retake Placement Quiz") { showingRetake = true }
                Button("End Course", role: .destructive) { confirmingEnd = true }
            } footer: {
                Text("Retaking the quiz rebuilds the path from your new answers. Lessons you've studied stay done.")
            }
        }
        .navigationTitle(course.title)
        .sheet(isPresented: $showingRetake) {
            CourseSetupView(retaking: course)
                .environment(store)
                .environment(preferences)
        }
        .confirmationDialog("End “\(course.title)”?", isPresented: $confirmingEnd, titleVisibility: .visible) {
            Button("End Course", role: .destructive) {
                store.deleteCourse(course.id)
                dismiss()
            }
        } message: {
            Text("Your study history stays: lessons you've done remain done everywhere.")
        }
    }

    private func header(_ course: Course, _ forecast: CourseForecast?) -> some View {
        let status = courseStatus(course, forecast)
        return HStack(spacing: 18) {
            ZStack {
                ProgressRing(progress: forecast?.fraction ?? 0, lineWidth: 10, tint: course.request.goal.tint)
                Text("\(Int(((forecast?.fraction ?? 0) * 100).rounded()))%")
                    .font(.title3.weight(.bold))
                    .monospacedDigit()
            }
            .frame(width: 84, height: 84)
            VStack(alignment: .leading, spacing: 4) {
                Label(course.request.goal.title, systemImage: course.request.goal.systemImage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(course.request.goal.tint)
                if let forecast {
                    Text("\(forecast.doneUnits) of \(forecast.totalUnits) lessons · \(formatMinutes(forecast.remainingMinutes)) left")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Text("\(formatMinutes(course.dailyMinutes)) a day" + (course.request.targetDay.map { " · target \($0.formatted(.dateTime.day().month(.abbreviated)))" } ?? ""))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if !status.text.isEmpty {
                    Text(status.text).font(.caption.weight(.medium)).foregroundStyle(status.tint)
                }
                let shared = store.overlap(of: course).count
                if shared > 0 {
                    Text("\(shared) lessons shared with your other courses")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 6)
    }

    @ViewBuilder
    private func pathSection(_ course: Course, tint: Color) -> some View {
        let remaining = course.path.filter { !store.isLearned($0) }
        let done = course.path.count - remaining.count
        Section {
            if remaining.isEmpty {
                Label("Every lesson in the path is done", systemImage: "checkmark.seal.fill")
                    .foregroundStyle(.green)
            }
            let shown = showAllPath ? remaining : Array(remaining.prefix(8))
            ForEach(shown, id: \.self) { id in unitRow(id, tint: tint) }
            if remaining.count > 8 {
                Button(showAllPath ? "Show Fewer" : "Show All \(remaining.count) Lessons") {
                    withAnimation { showAllPath.toggle() }
                }
            }
        } header: {
            Text("Path")
        } footer: {
            Text(done > 0 ? "\(done) done. Lessons come in this order, a day's worth at a time." : "Lessons come in this order, a day's worth at a time.")
        }
    }

    @ViewBuilder
    private func unitRow(_ id: String, tint: Color) -> some View {
        if let unit = store.catalog.unit(id) {
            UnitLink(route: UnitRoute(unitID: id)) {
                HStack {
                    if store.isLearned(id) {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(tint)
                    }
                    UnitTitle(unit: unit, showGroup: true)
                    Spacer(minLength: 8)
                    Text("\(unit.minutes) min")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

/// One item of a course's day: a check button and the unit.
struct CoursePlanRow: View {
    let item: PlanItem
    let tint: Color
    @Environment(StudyStore.self) private var store

    var body: some View {
        if let unit = store.catalog.unit(item.unitID) {
            HStack(spacing: 12) {
                CheckButton(isDone: store.isDone(item), tint: tint) {
                    withAnimation(.snappy) { store.toggle(item) }
                }
                UnitLink(route: UnitRoute(unitID: unit.id, review: item.kind == .review)) {
                    HStack {
                        UnitTitle(unit: unit, showGroup: true)
                            .opacity(store.isDone(item) ? 0.6 : 1)
                        Spacer(minLength: 8)
                        Text(item.kind == .review ? "review · \(item.minutes) min" : "\(item.minutes) min")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
}

struct AreaResultRow: View {
    let outcome: AreaOutcome
    @Environment(StudyStore.self) private var store

    var body: some View {
        let area = store.placementArea(outcome.areaID)
        HStack(spacing: 12) {
            Image(systemName: outcome.result.systemImage)
                .foregroundStyle(outcome.result.tint)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 2) {
                Text(area?.displayTitle ?? outcome.areaID).font(.subheadline)
                Text(areaCaption(area))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            Text(outcome.result.title + (outcome.inferred ? "*" : ""))
                .font(.caption.weight(.semibold))
                .foregroundStyle(outcome.result.tint)
        }
    }

    private func areaCaption(_ area: PlacementArea?) -> String {
        guard let area else { return "" }
        let subject = store.languages.first { $0.id == area.subject }?.name ?? area.subject
        let track = area.kind == .intro ? "Introduction" : "Deep Dive"
        return outcome.inferred ? "\(subject) \(track) · not asked, taken as new" : "\(subject) \(track)"
    }
}

// MARK: - Today

/// Today's next step in each active course, shown on the Today screen.
struct TodayCoursesSection: View {
    @Environment(StudyStore.self) private var store

    var body: some View {
        let courses = store.activeCourses
        if !courses.isEmpty {
            Section {
                ForEach(courses) { course in
                    let plan = store.coursePlans[course.id]
                    let next = plan?.items.first { !store.isDone($0) }
                    VStack(alignment: .leading, spacing: 4) {
                        CourseLink(courseID: course.id) {
                            HStack {
                                Label(course.title, systemImage: course.request.goal.systemImage)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(course.request.goal.tint)
                                Spacer()
                                if let plan {
                                    Text("\(plan.doneCount)/\(plan.items.count)")
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        if let next {
                            CoursePlanRow(item: next, tint: course.request.goal.tint)
                        } else {
                            Label("Done for today", systemImage: "checkmark.circle.fill")
                                .font(.subheadline)
                                .foregroundStyle(.green)
                        }
                    }
                    .padding(.vertical, 2)
                }
            } header: {
                Text("Courses")
            } footer: {
                Text("The next step in each of your courses. Open a course for its whole day.")
            }
        }
    }
}

// MARK: - Setup

/// Questionnaire, placement quiz and results, ending with a new (or rebuilt) course.
struct CourseSetupView: View {
    var retaking: Course?
    @Environment(StudyStore.self) private var store
    @Environment(Preferences.self) private var preferences
    @Environment(\.dismiss) private var dismiss

    enum Step: Int, Comparable {
        case goal, background, subjects, time, intro, quiz, results
        static func < (a: Step, b: Step) -> Bool { a.rawValue < b.rawValue }
    }

    @State private var step: Step = .goal
    @State private var request = CourseRequest()
    @State private var quiz: PlacementQuiz?
    @State private var reuse = true
    @State private var hasTarget = false
    @State private var targetDate = Date.now.addingTimeInterval(60 * 60 * 24 * 60)
    @State private var title = ""
    @State private var configured = false

    static let otherLanguages = ["Python", "JavaScript or TypeScript", "Java or Kotlin", "C or C++", "Go"]

    var body: some View {
        NavigationStack {
            Group {
                switch step {
                case .goal: goalStep
                case .background: backgroundStep
                case .subjects: subjectsStep
                case .time: timeStep
                case .intro: introStep
                case .quiz: quizStep
                case .results: resultsStep
                }
            }
            .navigationTitle(navigationTitle)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                if let back = previousStep {
                    ToolbarItem(placement: .navigation) {
                        Button("Back") { withAnimation { step = back } }
                    }
                }
            }
        }
        .environment(\.renderContext, RenderContext(wrapCode: preferences.wrapCode, showLineNumbers: preferences.showLineNumbers))
        #if os(macOS)
        .frame(minWidth: 560, minHeight: 620)
        #endif
        .onAppear(perform: configure)
    }

    private func configure() {
        guard !configured else { return }
        configured = true
        if let retaking {
            request = retaking.request
            title = retaking.title
            hasTarget = retaking.request.targetDay != nil
            if let day = retaking.request.targetDay { targetDate = day.date }
            step = .intro
        } else {
            request.dailyMinutes = 30
        }
    }

    private var navigationTitle: String {
        switch step {
        case .goal: "Your Goal"
        case .background: "What You Know"
        case .subjects: "Subjects"
        case .time: "Your Time"
        case .intro: "Placement Quiz"
        case .quiz: "Placement Quiz"
        case .results: "Your Course"
        }
    }

    private var previousStep: Step? {
        if retaking != nil { return nil }
        return switch step {
        case .goal, .quiz: nil
        case .background: .goal
        case .subjects: .background
        case .time: .subjects
        case .intro: .time
        case .results: nil
        }
    }

    private func next(_ step: Step) -> some View {
        Button {
            withAnimation { self.step = step }
        } label: {
            Text("Next").frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
    }

    // MARK: Questionnaire

    private var goalStep: some View {
        List {
            Section {
                ForEach(CourseGoal.allCases) { goal in
                    Button {
                        request.goal = goal
                        request.subjects = []
                        withAnimation { step = .background }
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: goal.systemImage)
                                .foregroundStyle(.white)
                                .frame(width: 34, height: 34)
                                .background(goal.tint.gradient, in: RoundedRectangle(cornerRadius: 8))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(goal.title).font(.body.weight(.medium)).foregroundStyle(.primary)
                                Text(goal.subtitle).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                            if request.goal == goal {
                                Image(systemName: "checkmark").foregroundStyle(Color.accentColor)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            } header: {
                Text("What do you want from this course?")
            } footer: {
                Text("You can run several courses at once, each with its own goal.")
            }
        }
    }

    private func knownBinding(_ key: String) -> Binding<Bool> {
        Binding(get: { request.known.contains(key) },
                set: { on in if on { request.known.insert(key) } else { request.known.remove(key) } })
    }

    private var backgroundStep: some View {
        Form {
            Section("Subjects in this app you already know") {
                ForEach(store.courseSubjects) { language in
                    Toggle(isOn: knownBinding(language.id)) {
                        Label(language.name, systemImage: language.systemImage)
                    }
                }
            }
            Section("Other languages you use") {
                ForEach(Self.otherLanguages, id: \.self) { name in
                    Toggle(name, isOn: knownBinding(name.lowercased()))
                }
            }
            Section {
                Picker("Experience", selection: $request.experience) {
                    ForEach(Experience.allCases) { Text($0.title).tag($0) }
                }
            } header: {
                Text("How long have you been programming?")
            } footer: {
                Text("This sets where the quiz starts. Knowing a subject starts its questions at a harder level.")
            }
            Section {
                Button {
                    if request.subjects.isEmpty {
                        request.subjects = request.goal.suggestedSubjects(known: request.known, manifest: store.manifest)
                    }
                    withAnimation { step = .subjects }
                } label: {
                    Text("Next").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
            .listRowBackground(Color.clear)
        }
    }

    private func subjectBinding(_ id: String) -> Binding<Bool> {
        Binding(get: { request.subjects.contains(id) },
                set: { on in
                    if on {
                        // Keep manifest order.
                        let order = store.courseSubjects.map(\.id)
                        request.subjects = order.filter { $0 == id || request.subjects.contains($0) }
                    } else {
                        request.subjects.removeAll { $0 == id }
                    }
                })
    }

    private var subjectsStep: some View {
        Form {
            Section {
                ForEach(store.courseSubjects) { language in
                    Toggle(isOn: subjectBinding(language.id)) {
                        VStack(alignment: .leading, spacing: 2) {
                            Label(language.name, systemImage: language.systemImage)
                            if let version = language.version {
                                Text(version).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            } header: {
                Text("What should this course cover?")
            } footer: {
                Text(subjectsFooter)
            }
            Section { next(.time).disabled(request.subjects.isEmpty) }
                .listRowBackground(Color.clear)
        }
    }

    private var subjectsFooter: String {
        switch request.goal {
        case .switchLanguage: "Pick the language you're moving to. The quiz starts higher for ideas your current language already covers."
        case .interview: "Interview courses use the interview guides plus the introduction lessons the quiz finds missing."
        case .systems, .backend: "Suggested for this goal. CS Fundamentals contributes only its \(request.goal == .systems ? "systems" : "backend") topics."
        default: "Suggested from your goal and what you know. Pick one or more."
        }
    }

    private var timeStep: some View {
        Form {
            Section {
                Picker("Minutes a day", selection: $request.dailyMinutes) {
                    ForEach([15, 30, 45, 60, 90], id: \.self) { Text("\($0)").tag($0) }
                }
                .pickerStyle(.segmented)
            } header: {
                Text("Minutes a day for this course")
            } footer: {
                Text("Already planned: \(formatMinutes(preferences.plan.dailyMinutes)) in your daily plan" + (store.courseMinutes > 0 ? " and \(formatMinutes(store.courseMinutes)) in other courses." : "."))
            }
            Section {
                Toggle("I have a target date", isOn: $hasTarget)
                if hasTarget {
                    DatePicker("Target", selection: $targetDate, in: Date.now..., displayedComponents: .date)
                }
            } footer: {
                Text("For an interview or a deadline. The course shows whether you're on track.")
            }
            Section {
                Button {
                    request.targetDay = hasTarget ? Day(targetDate) : nil
                    withAnimation { step = .intro }
                } label: {
                    Text("Next").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
            .listRowBackground(Color.clear)
        }
    }

    // MARK: Quiz

    private var introStep: some View {
        let areas = request.areas(banks: store.placementBanks)
        let reusable = retaking == nil ? store.reusableOutcomes().filter { entry in areas.contains { $0.id == entry.key } } : [:]
        let preview = store.makeQuiz(for: request, retaking: retaking, reuse: reuse)
        return Form {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    Label("About \(preview.maxQuestions) questions · \(max(3, preview.maxQuestions * 40 / 60)) minutes", systemImage: "checklist")
                        .font(.headline)
                    Text("The quiz covers \(areas.count) areas. It adapts as you go: a right answer moves up a level, a wrong one moves down, so it stays short.")
                        .font(.subheadline)
                    Text("Most questions are multiple choice or \"what does this print\". For short answers, think of your answer, reveal the model answer and grade yourself. Use \"I don't know\" rather than guessing: it makes the path fit better.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
            if !reusable.isEmpty {
                Section {
                    Toggle("Reuse \(reusable.count) recent results", isOn: $reuse)
                } footer: {
                    Text("You were quizzed on \(reusable.count) of these areas in the last 30 days in another course.")
                }
            }
            Section {
                Button {
                    quiz = store.makeQuiz(for: request, retaking: retaking, reuse: reuse)
                    withAnimation { step = quiz?.isFinished == true ? .results : .quiz }
                } label: {
                    Text("Start Quiz").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                Button("Skip the Quiz and Treat Everything as New") {
                    var skipped = store.makeQuiz(for: request, retaking: retaking, reuse: false)
                    for subject in request.subjects { skipped.skipSubject(subject) }
                    quiz = skipped
                    withAnimation { step = .results }
                }
                .frame(maxWidth: .infinity)
            }
            .listRowBackground(Color.clear)
        }
    }

    @ViewBuilder
    private var quizStep: some View {
        if quiz != nil {
            PlacementQuizView(quiz: Binding(get: { quiz! }, set: { quiz = $0 })) {
                withAnimation { step = .results }
            }
        }
    }

    // MARK: Results

    @ViewBuilder
    private var resultsStep: some View {
        if let quiz {
            let course = store.buildCourse(request, quiz: quiz, title: title.isEmpty ? request.goal.title : title, replacing: retaking)
            let forecast = store.courseScheduler.forecast(for: course, today: store.today, log: store.log)
            let outcomes = quiz.outcomes
            Form {
                Section {
                    TextField("Course name", text: $title, prompt: Text(request.goal.title))
                } header: {
                    Text("Name")
                }
                Section {
                    LabeledContent("Lessons to study", value: "\(forecast.totalUnits - forecast.doneUnits)")
                    LabeledContent("Optional reviews", value: "\(course.optional.count)")
                    LabeledContent("Study time", value: formatMinutes(forecast.remainingMinutes))
                    if let finish = forecast.finishDay {
                        LabeledContent("Done by", value: finish.formatted(.dateTime.day().month(.wide).year()))
                    }
                    if let behind = forecast.daysBehind, behind > 0 {
                        Text("That's about \(behind) days after your target. Going back to raise the minutes a day would close the gap.")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                } header: {
                    Text("Your Path")
                } footer: {
                    Text("At \(formatMinutes(request.dailyMinutes)) a day. Lessons you've already studied are counted as done.")
                }
                ForEach(request.subjects, id: \.self) { subject in
                    let areas = request.areas(banks: store.placementBanks).filter { $0.subject == subject }
                    Section(store.languages.first { $0.id == subject }?.name ?? subject) {
                        ForEach(areas) { area in
                            if let outcome = outcomes[area.id] { AreaResultRow(outcome: outcome) }
                        }
                    }
                }
                Section {
                    ForEach(AreaResult.allCases, id: \.self) { result in
                        Label {
                            Text("\(result.title): \(result.meaning)")
                        } icon: {
                            Image(systemName: result.systemImage).foregroundStyle(result.tint)
                        }
                        .font(.caption)
                    }
                    Text("* Not asked: the subject was skipped, the quiz ran out of questions, or earlier answers showed the area is new.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Section {
                    Button {
                        var final = course
                        final.title = title.trimmingCharacters(in: .whitespaces).isEmpty ? request.goal.title : title
                        final.isPaused = false
                        store.saveCourse(final)
                        dismiss()
                    } label: {
                        Text(retaking == nil ? "Start Course" : "Update Course").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                }
                .listRowBackground(Color.clear)
            }
        }
    }
}

// MARK: - Quiz view

struct PlacementQuizView: View {
    @Binding var quiz: PlacementQuiz
    var onFinish: () -> Void
    @Environment(StudyStore.self) private var store
    @State private var choice: Int?
    @State private var revealed = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                let total = quiz.askedCount + quiz.remainingEstimate
                VStack(alignment: .leading, spacing: 4) {
                    ProgressView(value: Double(quiz.askedCount), total: Double(max(total, 1)))
                    Text("Question \(quiz.askedCount + 1) of about \(max(total, quiz.askedCount + 1))")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                if let question = quiz.current {
                    questionCard(question)
                        .id(question.id)
                }
            }
            .padding()
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
        .onChange(of: quiz.isFinished, initial: true) { _, finished in
            if finished { onFinish() }
        }
    }

    private func subjectName(_ id: String) -> String {
        store.languages.first { $0.id == id }?.name ?? id
    }

    private func questionCard(_ question: PlacementQuestion) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("\(subjectName(question.subject)) · \(store.placementArea(question.areaID)?.displayTitle ?? "")")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(question.level.title)
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.accentColor.opacity(0.12), in: Capsule())
            }
            ForEach(Array(question.stem.enumerated()), id: \.offset) { _, block in
                BlockView(block: block)
            }
            if question.kind == .choice {
                choiceOptions(question)
            } else {
                shortAnswer(question)
            }
            if choice == nil, !revealed {
                HStack {
                    Button("I Don't Know") { submit(.wrong) }
                        .buttonStyle(.bordered)
                    Spacer()
                    Button("I'm New to \(subjectName(question.subject))") {
                        reset()
                        quiz.skipSubject(question.subject)
                    }
                    .buttonStyle(.borderless)
                    .font(.subheadline)
                }
                .padding(.top, 4)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 14))
    }

    @ViewBuilder
    private func choiceOptions(_ question: PlacementQuestion) -> some View {
        let correct = question.correctIndex ?? 0
        ForEach(Array(question.options.enumerated()), id: \.offset) { index, option in
            Button {
                guard choice == nil else { return }
                choice = index
            } label: {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image(systemName: symbol(index, correct: correct))
                        .foregroundStyle(color(index, correct: correct))
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(Array(option.enumerated()), id: \.offset) { _, block in BlockView(block: block) }
                    }
                    .foregroundStyle(.primary)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(color(index, correct: correct).opacity(choice == nil ? 0.06 : 0.12), in: RoundedRectangle(cornerRadius: 10))
                .contentShape(RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)
            .disabled(choice != nil)
        }
        if let choice {
            VStack(alignment: .leading, spacing: 8) {
                Label(choice == correct ? "Correct" : "Not quite",
                      systemImage: choice == correct ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .font(.headline)
                    .foregroundStyle(choice == correct ? .green : .red)
                ForEach(Array(question.explanation.enumerated()), id: \.offset) { _, block in BlockView(block: block) }
                Button {
                    submit(choice == correct ? .right : .wrong)
                } label: {
                    Text("Next").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .padding(.top, 4)
            }
        }
    }

    @ViewBuilder
    private func shortAnswer(_ question: PlacementQuestion) -> some View {
        if revealed {
            VStack(alignment: .leading, spacing: 10) {
                Text("Model answer").font(.subheadline.weight(.semibold))
                ForEach(Array(question.explanation.enumerated()), id: \.offset) { _, block in BlockView(block: block) }
                Divider()
                GradeBar(title: "How close was your answer?", selected: nil) { grade in
                    switch grade {
                    case .got: submit(.right)
                    case .partly: submit(.partly)
                    case .missed: submit(.wrong)
                    }
                }
            }
            .padding(14)
            .background(Color.accentColor.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
        } else {
            Text("Answer in your head or out loud, then compare with the model answer.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Button {
                revealed = true
            } label: {
                Label("Show Model Answer", systemImage: "lightbulb")
            }
            .buttonStyle(.bordered)
        }
    }

    private func submit(_ grade: PlacementGrade) {
        reset()
        withAnimation { quiz.answer(grade) }
    }

    private func reset() {
        choice = nil
        revealed = false
    }

    private func symbol(_ index: Int, correct: Int) -> String {
        guard let choice else { return "circle" }
        if index == correct { return "checkmark.circle.fill" }
        return index == choice ? "xmark.circle.fill" : "circle"
    }

    private func color(_ index: Int, correct: Int) -> Color {
        guard let choice else { return .accentColor }
        if index == correct { return .green }
        return index == choice ? .red : .secondary
    }
}
