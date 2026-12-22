import MarkdownCore
import MarkdownRendering
import StudyCore
import SwiftUI

/// The kinds of practice session, also used in `codingacademy://practice/<mode>` links.
enum PracticeMode: String, Hashable, CaseIterable {
    case cards, interview, exercises

    var title: String {
        switch self {
        case .cards: "Flashcards"
        case .interview: "Mock Interview"
        case .exercises: "Exercises"
        }
    }

    var systemImage: String {
        switch self {
        case .cards: "rectangle.on.rectangle.angled"
        case .interview: "person.wave.2"
        case .exercises: "checklist"
        }
    }
}

/// The Practice tab on the Mac: short sessions that test what you've studied, in the current
/// subject or across all of them.
struct PracticeView: View {
    @Environment(StudyStore.self) private var store

    var body: some View {
        List { PracticeSections() }
            .navigationTitle(store.practiceAllSubjects ? "Practice" : "Practice · \(store.practiceScopeName)")
    }
}

/// The practice modes as list sections: the subject picker and one section each with an
/// explanation, or (compact, for Today on iPhone) one section with three rows.
struct PracticeSections: View {
    var compact = false
    @Environment(StudyStore.self) private var store

    var body: some View {
        @Bindable var bindableStore = store
        let counts = store.cardCounts
        let exercises = store.studiedExercises
        let cardDetail = counts.due + counts.new == 0
            ? "Nothing due. Cards come from the Key definitions of lectures you've studied."
            : "\(counts.due) due · \(counts.new) new"
        let interviewDetail = store.practiceAllSubjects
            ? "\(store.interviewQuestions.count) questions from the interview guides"
            : "\(store.interviewQuestions.count) questions from the \(store.practiceScopeName) interview guide"
        let exerciseDetail = exercises.isEmpty
            ? "Study a lecture to unlock its exercises."
            : "\(exercises.count) from lectures you've studied"
        if compact {
            Section {
                NavigationLink(value: AppRoute.practice(.cards)) {
                    row(.cards, detail: cardDetail, badge: counts.due + min(counts.new, 10))
                }
                NavigationLink(value: AppRoute.practice(.interview)) {
                    row(.interview, detail: interviewDetail, badge: 0)
                }
                NavigationLink(value: AppRoute.practice(.exercises)) {
                    row(.exercises, detail: exerciseDetail, badge: 0)
                }
                .disabled(exercises.isEmpty)
                if store.languages.count > 1 {
                    Toggle("All Subjects", isOn: $bindableStore.practiceAllSubjects)
                }
            } header: {
                Text("Practice")
            } footer: {
                Text(store.practiceAllSubjects
                     ? "Short sessions on every subject you've studied. Your grades decide when cards and sections come back."
                     : "Short sessions on \(store.practiceScopeName). Your grades decide when cards and sections come back.")
            }
        } else {
            if store.languages.count > 1 {
                Section {
                    Picker("Practice", selection: $bindableStore.practiceAllSubjects) {
                        Text(store.language?.name ?? "Current Subject").tag(false)
                        Text("All Subjects").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                } footer: {
                    Text(store.practiceAllSubjects
                         ? "Cards, questions and exercises from every subject you've studied."
                         : "Only \(store.language?.name ?? "this subject"). Change the subject in Learn or Settings.")
                }
            }

            Section {
                NavigationLink(value: AppRoute.practice(.cards)) {
                    row(.cards, detail: cardDetail, badge: counts.due + min(counts.new, 10))
                }
            } footer: {
                Text("Terms from each lecture's Key definitions. Cards you know come back after 1, 3, 7, 16, 35 and 80 days; cards you miss come back tomorrow.")
            }

            Section {
                NavigationLink(value: AppRoute.practice(.interview)) {
                    row(.interview, detail: interviewDetail, badge: 0)
                }
            } footer: {
                Text("Random questions against the clock. Answer out loud, then compare with the model answer and grade yourself. Missed questions bring their section back for review.")
            }

            Section {
                NavigationLink(value: AppRoute.practice(.exercises)) {
                    row(.exercises, detail: exerciseDetail, badge: 0)
                }
                .disabled(exercises.isEmpty)
            } footer: {
                Text("Predict-the-output and multiple-choice questions on the deep-dive lectures, checked by the app. Each lecture's exercises are also at the end of the lecture.")
            }
        }
    }

    private func row(_ mode: PracticeMode, detail: String, badge: Int) -> some View {
        HStack(spacing: 14) {
            Image(systemName: mode.systemImage)
                .font(.title2)
                .foregroundStyle(.tint)
                .frame(width: 36)
            VStack(alignment: .leading, spacing: 3) {
                Text(mode.title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            if badge > 0 {
                Text("\(badge)")
                    .font(.caption.weight(.bold).monospacedDigit())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(.tint, in: Capsule())
                    .foregroundStyle(.white)
            }
        }
        .padding(.vertical, 4)
    }
}

struct PracticeSessionView: View {
    let mode: PracticeMode
    @Environment(Preferences.self) private var preferences

    var body: some View {
        Group {
            switch mode {
            case .cards: FlashcardSessionView()
            case .interview: MockInterviewView()
            case .exercises: ExerciseSessionView()
            }
        }
        .environment(\.renderContext, RenderContext(wrapCode: preferences.wrapCode, showLineNumbers: preferences.showLineNumbers))
        #if os(iOS)
        .dynamicTypeSize(preferences.dynamicTypeSize)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .navigationTitle(mode.title)
    }
}

/// "From Lecture 02 · Moves, drops and drop flags", opening the lecture. With every subject in
/// practice, the subject's name comes first: "From Rust · Lecture 02 · …".
private struct SourceLink: View {
    let unitID: String
    @Environment(StudyStore.self) private var store

    var body: some View {
        if let unit = store.catalog.unit(unitID) {
            let subject = store.practiceAllSubjects ? store.language(of: unit.track).map { "\($0.name) · " } ?? "" : ""
            UnitLink(route: UnitRoute(unitID: unit.id)) {
                Label("From \(subject)\(unit.displayTitle)", systemImage: unit.track.systemImage)
                    .font(.caption)
                    .lineLimit(1)
            }
        }
    }
}

private struct SessionSummary: View {
    let title: String
    let grades: [RecallGrade]
    var restart: (() -> Void)?

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 54))
                .foregroundStyle(.green)
            Text(title).font(.title2.weight(.bold))
            if !grades.isEmpty {
                HStack(spacing: 18) {
                    ForEach(RecallGrade.ordered.reversed(), id: \.self) { grade in
                        Label("\(grades.filter { $0 == grade }.count)", systemImage: grade.systemImage)
                            .foregroundStyle(grade.tint)
                            .font(.headline.monospacedDigit())
                    }
                }
            }
            if let restart {
                Button("Another Round", action: restart)
                    .buttonStyle(.borderedProminent)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}

private struct SessionProgress: View {
    let index: Int
    let count: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ProgressView(value: Double(index), total: Double(max(count, 1)))
            Text("\(min(index + 1, count)) of \(count)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Flashcards

struct FlashcardSessionView: View {
    @Environment(StudyStore.self) private var store
    @Environment(Preferences.self) private var preferences
    @State private var queue: [Flashcard] = []
    @State private var index = 0
    @State private var isFlipped = false
    @State private var grades: [RecallGrade] = []
    @State private var requeued: Set<String> = []
    @State private var started = false
    @State private var confirmReset = false

    /// Cards from lectures you've studied, whatever their schedule.
    private var studiedCards: [Flashcard] {
        store.flashcards.filter { store.log.isLearned($0.unitID) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if !started {
                    ProgressView().frame(maxWidth: .infinity)
                } else if queue.isEmpty {
                    ContentUnavailableView {
                        Label("No Cards Due", systemImage: "rectangle.on.rectangle.angled")
                    } description: {
                        Text("Cards come from the Key definitions of lectures you've studied. Come back when some are due.")
                    } actions: {
                        if !studiedCards.isEmpty {
                            Button("Practice All Studied Cards", action: practiceAll)
                                .buttonStyle(.borderedProminent)
                        }
                    }
                } else if index >= queue.count {
                    SessionSummary(title: "Session done", grades: grades, restart: start)
                } else {
                    SessionProgress(index: index, count: queue.count)
                    card(queue[index])
                }
            }
            .padding(20)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .onAppear { if !started { start() } }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button("Start Over", systemImage: "arrow.clockwise", action: start)
                    Button("Practice All Studied Cards", systemImage: "shuffle", action: practiceAll)
                        .disabled(studiedCards.isEmpty)
                    Divider()
                    Picker(selection: Binding(get: { preferences.cardStyle }, set: { preferences.cardStyle = $0 })) {
                        Text("Mixed").tag("mixed")
                        Text("Term First").tag(CardFace.term.rawValue)
                        Text("Definition First").tag(CardFace.definition.rawValue)
                        Text("Fill in the Blank").tag(CardFace.cloze.rawValue)
                    } label: {
                        Label("Card Style", systemImage: "rectangle.2.swap")
                    }
                    .pickerStyle(.menu)
                    Divider()
                    Button("Reset Card Progress…", systemImage: "arrow.counterclockwise", role: .destructive) {
                        confirmReset = true
                    }
                    .disabled(store.cardGradeCount == 0)
                } label: {
                    Label("Session Options", systemImage: "ellipsis.circle")
                }
            }
        }
        .confirmationDialog("Reset card progress?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Reset \(store.cardGradeCount) Card Grades", role: .destructive) {
                store.resetCardProgress()
                start()
            }
        } message: {
            Text(store.practiceAllSubjects
                 ? "Every card in every subject becomes new again and its schedule starts over. Lecture progress and reviews aren't affected. This can't be undone."
                 : "Every \(store.practiceScopeName) card becomes new again and its schedule starts over. Other subjects, lecture progress and reviews aren't affected. This can't be undone.")
        }
    }

    /// Rebuilds the session from the schedule: due cards, then new ones.
    private func start() {
        begin(store.cardScheduler.session(from: store.flashcards, on: store.today, log: store.log))
    }

    /// A session of up to 30 studied cards, ignoring the schedule; cards you missed come first.
    private func practiceAll() {
        let ordered = studiedCards.shuffled().sorted {
            (store.log.lastGrade(ofItem: $0.id)?.grade ?? .got) < (store.log.lastGrade(ofItem: $1.id)?.grade ?? .got)
        }
        begin(Array(ordered.prefix(30)))
    }

    private func begin(_ cards: [Flashcard]) {
        queue = cards
        index = 0
        grades = []
        requeued = []
        isFlipped = false
        started = true
    }

    /// The side this card is shown from, by the Card Style setting. Mixed varies it by card and day.
    private func face(of card: Flashcard) -> CardFace {
        switch CardFace(rawValue: preferences.cardStyle) {
        case .cloze?: card.cloze == nil ? .term : .cloze
        case let face?: face
        case nil: card.mixedFace(on: store.today)
        }
    }

    private func caption(_ text: String) -> some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .textCase(.uppercase)
    }

    private func blocks(_ blocks: [MarkdownBlock]) -> some View {
        ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
            ExpandableBlock(block: block)
        }
    }

    private func card(_ card: Flashcard) -> some View {
        let face = face(of: card)
        return VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 14) {
                switch (face, isFlipped) {
                case (.term, false):
                    caption("What does this mean?")
                    BlockView(block: .heading(level: 2, content: card.term, anchor: ""))
                case (.definition, false):
                    caption("Which term is this?")
                    blocks(card.definitionHidingTerm)
                case (.cloze, false):
                    caption("Fill in the blank")
                    BlockView(block: .heading(level: 3, content: card.term, anchor: ""))
                    blocks(card.cloze?.blocks ?? card.definition)
                case (_, true):
                    caption(face == .cloze ? "Answer" : "Definition")
                    BlockView(block: .heading(level: 2, content: card.term, anchor: ""))
                    if face == .cloze, let answer = card.cloze?.answer {
                        Label(answer, systemImage: "checkmark.circle.fill")
                            .font(.headline)
                            .foregroundStyle(.green)
                    }
                    blocks(card.definition)
                    if !card.example.isEmpty {
                        caption("Example").padding(.top, 4)
                        blocks(card.example)
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, minHeight: 200, alignment: .topLeading)
            .background(TrackKind.deepDive.tint.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(TrackKind.deepDive.tint.opacity(0.25)))
            .contentShape(RoundedRectangle(cornerRadius: 16))
            .onTapGesture { if !isFlipped { isFlipped = true } }

            if isFlipped {
                GradeBar(title: "Did you know it?", selected: nil) { grade in
                    store.gradeItem(card.id, unitID: card.unitID, grade, source: .card)
                    grades.append(grade)
                    // A missed card comes round once more at the end of the session.
                    if grade == .missed, !requeued.contains(card.id) {
                        requeued.insert(card.id)
                        queue.append(card)
                    }
                    isFlipped = false
                    index += 1
                }
            } else {
                Button { isFlipped = true } label: {
                    Label(face == .term ? "Show Definition" : "Show Answer", systemImage: "arrow.trianglehead.2.clockwise.rotate.90")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.space, modifiers: [])
            }
            SourceLink(unitID: card.unitID)
        }
    }
}

// MARK: - Mock interview

struct MockInterviewView: View {
    @Environment(StudyStore.self) private var store
    @AppStorage("mockInterview.count") private var questionCount = 5
    @AppStorage("mockInterview.seconds") private var secondsPerQuestion = 180
    @AppStorage("mockInterview.studiedOnly") private var studiedOnly = false

    @State private var questions: [InterviewQuestion] = []
    @State private var index = 0
    @State private var isRevealed = false
    @State private var deadline = Date.now
    @State private var grades: [String: RecallGrade] = [:]
    @State private var phase = Phase.setup
    @State private var answer = ""
    @State private var feedback: [String: AnswerFeedback] = [:]
    @State private var speech: SpeechStats?
    @State private var dictation = AnswerDictation()

    private let grader = AnswerGrader()

    private enum Phase { case setup, running, done }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                switch phase {
                case .setup: setup
                case .running: if index < questions.count { question(questions[index]) }
                case .done: summary
                }
            }
            .padding(20)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
    }

    private var pool: [InterviewQuestion] {
        studiedOnly ? store.interviewQuestions.filter { store.isLearned($0.unitID) } : store.interviewQuestions
    }

    private var setup: some View {
        VStack(alignment: .leading, spacing: 18) {
            Label("Answer each question as you would in an interview: type it, or tap the microphone and say it. Then check your answer against the key points, or reveal the model answer and grade yourself.",
                  systemImage: "person.wave.2")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Form {
                Picker("Questions", selection: $questionCount) {
                    ForEach([3, 5, 10, 15], id: \.self) { Text("\($0)").tag($0) }
                }
                Picker("Time per question", selection: $secondsPerQuestion) {
                    ForEach([60, 120, 180, 300], id: \.self) { Text("\($0 / 60) min").tag($0) }
                }
                Toggle("Only sections I've studied", isOn: $studiedOnly)
                LabeledContent("Available", value: "\(pool.count) questions")
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
            .frame(minHeight: 260)
            .scrollDisabled(true)
            Button { start() } label: {
                Label("Start Interview", systemImage: "play.fill")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .disabled(pool.isEmpty)
        }
    }

    /// Questions you missed or half-knew last time come first, then ones you haven't seen,
    /// then the rest, each group shuffled.
    private func start() {
        var missed: [InterviewQuestion] = [], unseen: [InterviewQuestion] = [], known: [InterviewQuestion] = []
        for question in pool {
            switch store.log.lastGrade(ofItem: question.id)?.grade {
            case .missed?, .partly?: missed.append(question)
            case nil: unseen.append(question)
            case .got?: known.append(question)
            }
        }
        questions = Array((missed.shuffled() + unseen.shuffled() + known.shuffled()).prefix(questionCount))
        grades = [:]
        feedback = [:]
        index = 0
        beginQuestion()
        phase = .running
    }

    private func beginQuestion() {
        isRevealed = false
        answer = ""
        speech = nil
        dictation.reset()
        dictation.onText = { text in answer = text }
        deadline = .now.addingTimeInterval(TimeInterval(secondsPerQuestion))
    }

    private func question(_ question: InterviewQuestion) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                SessionProgress(index: index, count: questions.count)
                Spacer()
                if !isRevealed {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        let left = max(0, Int(deadline.timeIntervalSince(context.date).rounded(.up)))
                        Label(String(format: "%d:%02d", left / 60, left % 60), systemImage: left == 0 ? "bell.fill" : "timer")
                            .font(.title3.weight(.semibold).monospacedDigit())
                            .foregroundStyle(left == 0 ? .red : left <= 20 ? .orange : .primary)
                            .contentTransition(.numericText(countsDown: true))
                    }
                }
            }
            BlockView(block: .heading(level: 2, content: question.prompt, anchor: ""))
            ForEach(Array(question.stem.enumerated()), id: \.offset) { _, block in
                BlockView(block: block)
            }
            SourceLink(unitID: question.unitID)

            let points = store.keyPoints[question.id] ?? []
            if isRevealed {
                if let result = feedback[question.id] {
                    AnswerFeedbackView(feedback: result, speech: speech)
                }
                VStack(alignment: .leading, spacing: 12) {
                    Text("Model answer").font(.caption.weight(.semibold)).foregroundStyle(.secondary).textCase(.uppercase)
                    ForEach(Array(question.answer.enumerated()), id: \.offset) { _, block in
                        BlockView(block: block)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(TrackKind.interview.tint.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(TrackKind.interview.tint.opacity(0.25)))

                GradeBar(title: feedback[question.id] == nil ? "How was your answer?" : "Your grade (suggested one filled in)",
                         selected: feedback[question.id]?.suggested) { grade in
                    store.gradeItem(question.id, unitID: question.unitID, grade, source: .interview)
                    grades[question.id] = grade
                    if index + 1 < questions.count {
                        index += 1
                        beginQuestion()
                    } else {
                        phase = .done
                    }
                }
            } else {
                AnswerInput(text: $answer, dictation: dictation,
                            hints: points.flatMap(\.phrases))
                if !points.isEmpty {
                    Button { check(question, points: points) } label: {
                        Label("Check My Answer", systemImage: "checklist")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 4)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(TrackKind.interview.tint)
                    .disabled(answer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                if points.isEmpty {
                    revealButton("Reveal Model Answer").buttonStyle(.borderedProminent)
                } else {
                    revealButton("Skip Feedback, Show Answer").buttonStyle(.bordered)
                }
            }
            Button("End Interview", role: .destructive) {
                dictation.stop()
                phase = grades.isEmpty ? .setup : .done
            }
                .buttonStyle(.borderless)
                .font(.subheadline)
        }
    }

    private func revealButton(_ title: String) -> some View {
        Button { dictation.stop(); isRevealed = true } label: {
            Label(title, systemImage: "eye")
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)
        }
        .tint(TrackKind.interview.tint)
    }

    private func check(_ question: InterviewQuestion, points: [KeyPoint]) {
        dictation.stop()
        feedback[question.id] = grader.grade(answer, points: points)
        speech = dictation.spokenSeconds > 0 ? SpeechStats(transcript: answer, seconds: dictation.spokenSeconds) : nil
        isRevealed = true
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 12) {
            SessionSummary(title: "Interview done", grades: Array(grades.values)) { phase = .setup }
            ForEach(questions.filter { grades[$0.id] != nil }) { question in
                if let grade = grades[question.id] {
                    VStack(alignment: .leading, spacing: 4) {
                        Label(question.promptText, systemImage: grade.systemImage)
                            .foregroundStyle(grade.tint)
                            .font(.subheadline)
                        if let missed = feedback[question.id]?.missed.filter({ $0.weight == .must }), !missed.isEmpty {
                            ForEach(missed, id: \.text) { point in
                                Text("Missed: \(point.text)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .padding(.leading, 28)
                            }
                        }
                    }
                }
            }
            if grades.values.contains(where: { $0 != .got }) {
                Text("Sections with missed or partial answers come back in your review plan.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Exercises

/// One multiple-choice exercise: pick an option, then see whether it was right and why.
struct ExerciseCard: View {
    let exercise: Exercise
    var showSource = false
    var onAnswer: ((Bool) -> Void)?
    @Environment(StudyStore.self) private var store
    @State private var choice: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(exercise.title, systemImage: "questionmark.circle")
                .font(.headline)
            ForEach(Array(exercise.stem.enumerated()), id: \.offset) { _, block in
                BlockView(block: block)
            }
            ForEach(Array(exercise.options.enumerated()), id: \.offset) { index, option in
                Button {
                    guard choice == nil else { return }
                    choice = index
                    let right = index == exercise.correctIndex
                    store.gradeItem(exercise.id, unitID: exercise.unitID, right ? .got : .missed, source: .exercise)
                    onAnswer?(right)
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Image(systemName: symbol(for: index))
                            .foregroundStyle(color(for: index))
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(Array(option.enumerated()), id: \.offset) { _, block in
                                BlockView(block: block)
                            }
                        }
                        .foregroundStyle(.primary)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(color(for: index).opacity(choice == nil ? 0.06 : 0.12), in: RoundedRectangle(cornerRadius: 10))
                    .contentShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                .disabled(choice != nil)
            }
            if let choice {
                VStack(alignment: .leading, spacing: 8) {
                    Label(choice == exercise.correctIndex ? "Correct" : "Not quite",
                          systemImage: choice == exercise.correctIndex ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.headline)
                        .foregroundStyle(choice == exercise.correctIndex ? .green : .red)
                    ForEach(Array(exercise.explanation.enumerated()), id: \.offset) { _, block in
                        BlockView(block: block)
                    }
                    if onAnswer == nil {
                        Button("Try Again") { self.choice = nil }
                            .buttonStyle(.borderless)
                            .font(.subheadline)
                    }
                }
            }
            if showSource { SourceLink(unitID: exercise.unitID) }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 14))
        .sensoryFeedback(trigger: choice) { _, new in
            guard let new else { return nil }
            return new == exercise.correctIndex ? .success : .error
        }
    }

    private func symbol(for index: Int) -> String {
        guard let choice else { return "circle" }
        if index == exercise.correctIndex { return "checkmark.circle.fill" }
        return index == choice ? "xmark.circle.fill" : "circle"
    }

    private func color(for index: Int) -> Color {
        guard let choice else { return .accentColor }
        if index == exercise.correctIndex { return .green }
        return index == choice ? .red : .secondary
    }
}

/// Up to ten exercises from lectures you've studied: ones you got wrong or haven't tried first.
struct ExerciseSessionView: View {
    @Environment(StudyStore.self) private var store
    @State private var exercises: [Exercise] = []
    @State private var index = 0
    @State private var answered = false
    @State private var results: [RecallGrade] = []
    @State private var started = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if !started {
                    ProgressView().frame(maxWidth: .infinity)
                } else if exercises.isEmpty {
                    ContentUnavailableView("No Exercises Yet", systemImage: "checklist",
                                           description: Text("Study a lecture to unlock its exercises."))
                } else if index >= exercises.count {
                    SessionSummary(title: "\(results.filter { $0 == .got }.count) of \(results.count) correct",
                                   grades: results, restart: start)
                } else {
                    SessionProgress(index: index, count: exercises.count)
                    ExerciseCard(exercise: exercises[index], showSource: true) { right in
                        results.append(right ? .got : .missed)
                        answered = true
                    }
                    .id(exercises[index].id)
                    if answered {
                        Button {
                            answered = false
                            index += 1
                        } label: {
                            Label(index + 1 < exercises.count ? "Next" : "Finish", systemImage: "arrow.right")
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 4)
                        }
                        .buttonStyle(.borderedProminent)
                        .keyboardShortcut(.defaultAction)
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
        .onAppear { if !started { start() } }
    }

    private func start() {
        var wrong: [Exercise] = [], fresh: [Exercise] = [], right: [Exercise] = []
        for exercise in store.studiedExercises {
            switch store.log.lastGrade(ofItem: exercise.id)?.grade {
            case nil: fresh.append(exercise)
            case .got?: right.append(exercise)
            default: wrong.append(exercise)
            }
        }
        exercises = Array((wrong.shuffled() + fresh + right.shuffled()).prefix(10))
        index = 0
        answered = false
        results = []
        started = true
    }
}
