import MarkdownCore
import MarkdownRendering
import StudyCore
import SwiftUI

/// Reads one lecture or cheatsheet section with the Markdown Viewer renderer.
struct UnitReaderView: View {
    let route: UnitRoute

    @Environment(StudyStore.self) private var store
    @Environment(Preferences.self) private var preferences
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.unitNavigator) private var navigator
    @State private var scrollTarget: Int?
    @State private var confirmUndo = false
    @State private var linkError: String?
    @State private var openCard: Flashcard?
    @State private var showTutor = false
    private let listener = ListenController.shared

    var body: some View {
        if let unit = store.catalog.unit(route.unitID), let content = store.content(for: unit.track) {
            reader(unit, content)
        } else {
            ContentUnavailableView("Not Found", systemImage: "questionmark.folder",
                                   description: Text("This section isn't in the bundled content any more."))
        }
    }

    private func reader(_ unit: StudyUnit, _ content: TrackContent) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 14) {
                    meta(unit)
                    if unit.track.kind == .deepDive, !unit.isReference {
                        BuildsOnPanel(unit: unit)
                    }
                    ForEach(Array(zip(unit.blocks, store.blocks(of: unit))), id: \.0) { index, block in
                        ExpandableBlock(block: block)
                            .padding(isListening(to: index, in: unit) ? 6 : 0)
                            .background(isListening(to: index, in: unit) ? unit.track.tint.opacity(0.1) : .clear,
                                        in: RoundedRectangle(cornerRadius: 8))
                            .id(index)
                        if let answers = content.answers.answers(after: index, in: unit) {
                            AnswerReveal(section: answers, tint: unit.track.tint, unitID: unit.id,
                                         source: route.review ? .review : .answers)
                        }
                    }
                    let exercises = store.exercises(in: unit.id)
                    if !exercises.isEmpty {
                        Label("Exercises", systemImage: "checklist")
                            .font(.title3.weight(.bold))
                            .padding(.top, 20)
                        ForEach(exercises) { exercise in
                            ExerciseCard(exercise: exercise)
                        }
                    }
                    footer(unit)
                        .padding(.top, 20)
                }
                .padding(.horizontal, sizeClass == .compact ? 18 : 32)
                .padding(.vertical, 16)
                .frame(maxWidth: 900)
                .frame(maxWidth: .infinity)
            }
            .onChange(of: scrollTarget) { _, target in
                guard let target else { return }
                withAnimation(.snappy) { proxy.scrollTo(target, anchor: .top) }
                scrollTarget = nil
            }
            .onChange(of: listener.currentBlock) { _, block in
                // Follow along while listening.
                guard let block, listener.unitID == unit.id else { return }
                withAnimation(.easeInOut) { proxy.scrollTo(block, anchor: .center) }
            }
            .task(id: route.blockIndex) {
                // Opened at a search match: let the lazy stack lay out first.
                guard let index = route.blockIndex else { return }
                try? await Task.sleep(for: .milliseconds(250))
                proxy.scrollTo(index, anchor: .top)
            }
        }
        .safeAreaInset(edge: .bottom) {
            if listener.unitID == unit.id {
                ListenBar(unit: unit)
            }
        }
        .sheet(item: $openCard) { card in
            TermSheet(card: card) { unitID in navigator.push(UnitRoute(unitID: unitID)) }
        }
        .sheet(isPresented: $showTutor) {
            TutorView(topic: .unit(unit, text: store.blocks(of: unit).map(\.plainText).joined(separator: "\n\n")))
        }
        .environment(\.renderContext, RenderContext(wrapCode: preferences.wrapCode, showLineNumbers: preferences.showLineNumbers))
        .environment(\.openURL, OpenURLAction { handleLink($0, unit: unit, content: content) })
        #if os(iOS)
        .dynamicTypeSize(preferences.dynamicTypeSize)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .navigationTitle(unit.label.isEmpty ? unit.title : unit.label)
        .toolbar { toolbar(unit) }
        .confirmationDialog("Mark “\(unit.title)” as not studied?", isPresented: $confirmUndo, titleVisibility: .visible) {
            Button("Mark as Not Studied", role: .destructive) { store.unmarkLearned(unit.id) }
        } message: {
            Text("Its review history is removed too.")
        }
        .alert("Can't Open Link", isPresented: Binding(get: { linkError != nil }, set: { if !$0 { linkError = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(linkError ?? "")
        }
    }

    private func meta(_ unit: StudyUnit) -> some View {
        HStack(spacing: 8) {
            Label(unit.track.title, systemImage: unit.track.systemImage)
                .foregroundStyle(unit.track.tint)
            if let group = store.catalog.group(unit.groupID) {
                Text("·")
                Text([group.label, group.title].filter { !$0.isEmpty }.joined(separator: " · "))
                    .lineLimit(1)
            }
            Spacer()
            Label(unit.isReference ? "Reference" : "≈ \(formatMinutes(route.review ? unit.reviewMinutes : unit.minutes))",
                  systemImage: unit.isReference ? "books.vertical" : "clock")
        }
        .font(.caption.weight(.medium))
        .foregroundStyle(.secondary)
    }

    @ToolbarContentBuilder
    private func toolbar(_ unit: StudyUnit) -> some ToolbarContent {
        #if os(macOS)
        // The footer buttons sit at the end of a long page, so the Mac also gets them in the
        // toolbar. Their keyboard shortcuts are in the Lesson menu (LessonCommands), not here.
        ToolbarItemGroup(placement: .navigation) {
            let previous = store.catalog.unit(before: unit.id)
            let next = store.catalog.unit(after: unit.id)
            Button {
                if let previous { navigator.replace(with: UnitRoute(unitID: previous.id)) }
            } label: {
                Label("Previous", systemImage: "chevron.up")
            }
            .help(previous.map { "Previous: \($0.displayTitle)" } ?? "Previous")
            .disabled(previous == nil)
            Button {
                if let next { navigator.replace(with: UnitRoute(unitID: next.id)) }
            } label: {
                Label("Next", systemImage: "chevron.down")
            }
            .help(next.map { "Next: \($0.displayTitle)" } ?? "Next")
            .disabled(next == nil)
        }
        #endif
        ToolbarItemGroup(placement: .primaryAction) {
            Button {
                if listener.unitID == unit.id {
                    listener.stop()
                } else {
                    listener.play(unit, blocks: Array(zip(unit.blocks, store.blocks(of: unit))).map { ($0.0, $0.1) },
                                  preferences: preferences)
                }
            } label: {
                Label(listener.unitID == unit.id ? "Stop Listening" : "Listen",
                      systemImage: listener.unitID == unit.id ? "headphones.slash" : "headphones")
            }
            .help("Read this lesson aloud")
            Button { showTutor = true } label: {
                Label("Ask Tutor", systemImage: "sparkles")
            }
            .help("Ask the on-device tutor about this lesson")
            Menu {
                #if os(iOS)
                Button { preferences.decreaseText() } label: { Label("Smaller Text", systemImage: "textformat.size.smaller") }
                Button { preferences.increaseText() } label: { Label("Larger Text", systemImage: "textformat.size.larger") }
                #endif
                @Bindable var preferences = preferences
                Toggle(isOn: $preferences.wrapCode) { Label("Wrap Code", systemImage: "text.word.spacing") }
                Toggle(isOn: $preferences.showLineNumbers) { Label("Line Numbers", systemImage: "list.number") }
            } label: {
                Label("Display", systemImage: "textformat.size")
            }

            if !unit.isReference {
                doneToolbarButton(unit)
            }
        }
    }

    @ViewBuilder
    private func doneToolbarButton(_ unit: StudyUnit) -> some View {
        if route.review, store.isLearned(unit.id) {
            let done = store.isReviewedToday(unit.id)
            Button {
                withAnimation { done ? store.unmarkReviewedToday(unit.id) : store.markReviewed(unit.id) }
            } label: {
                Label(done ? "Reviewed" : "Mark Reviewed", systemImage: done ? "checkmark.circle.fill" : "checkmark.circle")
            }
        } else {
            let done = store.isLearned(unit.id)
            Button {
                if done { confirmUndo = true } else { withAnimation { store.markLearned(unit.id) } }
            } label: {
                Label(done ? "Studied" : "Mark as Studied", systemImage: done ? "checkmark.circle.fill" : "checkmark.circle")
            }
        }
    }

    private func isListening(to index: Int, in unit: StudyUnit) -> Bool {
        listener.unitID == unit.id && listener.currentBlock == index
    }

    @ViewBuilder
    private func footer(_ unit: StudyUnit) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Divider()
            if !unit.isReference {
                status(unit)
            }
            if unit.track.kind == .deepDive {
                PrerequisiteChips(title: "Used later in", links: store.dependents(of: unit.id))
            }
            HStack {
                if let previous = store.catalog.unit(before: unit.id) {
                    Button { navigator.replace(with: UnitRoute(unitID: previous.id)) } label: {
                        Label(previous.label.isEmpty ? "Previous" : previous.label, systemImage: "chevron.left")
                    }
                }
                Spacer()
                if let next = store.catalog.unit(after: unit.id) {
                    Button { navigator.replace(with: UnitRoute(unitID: next.id)) } label: {
                        Label(next.label.isEmpty ? "Next" : next.label, systemImage: "chevron.right")
                            .labelStyle(TrailingIconLabelStyle())
                    }
                }
            }
            .buttonStyle(.bordered)
        }
    }

    @ViewBuilder
    private func status(_ unit: StudyUnit) -> some View {
        if !store.isLearned(unit.id) {
            Button {
                withAnimation(.snappy) { store.markLearned(unit.id) }
            } label: {
                Label("Mark as Studied", systemImage: "checkmark.circle")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .tint(unit.track.tint)
        } else if route.review, !store.isReviewedToday(unit.id) {
            VStack(alignment: .leading, spacing: 8) {
                GradeBar(title: "Reviewed it? How well did you remember it?", selected: nil) { grade in
                    withAnimation(.snappy) { store.gradeUnit(unit.id, grade, source: .review) }
                }
                Text("Got It moves it to a longer interval, Partly repeats this one, Missed brings it back tomorrow.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        } else {
            VStack(alignment: .leading, spacing: 4) {
                if let day = store.learnedDay(unit.id) {
                    Label("Studied \(day.relativeName)", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(unit.track.tint)
                        .font(.headline)
                }
                let reviews = store.reviewCount(unit.id)
                if reviews > 0 {
                    Text(store.isReviewedToday(unit.id) ? "Reviewed today · \(reviews) review\(reviews == 1 ? "" : "s") so far"
                                                         : "\(reviews) review\(reviews == 1 ? "" : "s") so far")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                if let grade = store.todayGrade(unit.id, source: .review) ?? store.todayGrade(unit.id, source: .answers) {
                    Label("Today: \(grade.title)", systemImage: grade.systemImage)
                        .font(.subheadline)
                        .foregroundStyle(grade.tint)
                }
                if let next = store.nextReviewDay(unit.id) {
                    Label("Next review \(next.relativeName)", systemImage: "calendar")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: Links

    private func handleLink(_ url: URL, unit: StudyUnit, content: TrackContent) -> OpenURLAction.Result {
        if let destination = InternalLink.destination(from: url), let card = store.aids.card(forDestination: destination) {
            openCard = card
            return .handled
        }
        guard let destination = InternalLink.destination(from: url) else {
            // A web link: Markdown references (Swift Evolution, the Swift book) open in the app,
            // other pages in the browser.
            if let result = WebLinks.open(url, navigator: navigator) { return result }
            linkError = "Links of this kind (\(url.scheme ?? "unknown"):) can't be opened from a lesson."
            return .handled
        }
        guard destination.hasPrefix("#") else {
            linkError = "“\(destination)” points outside this study guide."
            return .handled
        }
        let anchor = String(destination.dropFirst())
        guard let target = content.unit(forAnchor: anchor) else {
            linkError = "There's no section named “\(anchor)”."
            return .handled
        }
        if target.id == unit.id {
            let decoded = anchor.removingPercentEncoding ?? anchor
            scrollTarget = content.document.anchors[decoded] ?? content.document.anchors[Slugger.baseSlug(decoded)]
        } else {
            navigator.push(UnitRoute(unitID: target.id))
        }
        return .handled
    }
}

/// Model answers for a question section, hidden until asked for so you can answer first.
struct AnswerReveal: View {
    let section: AnswerSection
    let tint: Color
    /// The unit the answers grade; nil shows the answers without a grade bar.
    var unitID: String?
    var source: RecallSource = .answers
    @Environment(StudyStore.self) private var store
    @State private var isShown = false

    private var isSingle: Bool { AnswerKeyTitle.isDiscussion(section.title) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button {
                // No animation: inside the reader's LazyVStack, the blocks below would briefly
                // overlap the answers while the row grows.
                isShown.toggle()
            } label: {
                Label(isShown ? (isSingle ? "Hide Answer" : "Hide Answers") : (isSingle ? "Show Answer" : "Show Answers"),
                      systemImage: isShown ? "eye.slash" : "lightbulb")
            }
            .buttonStyle(.bordered)
            .tint(tint)

            if isShown {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Try answering on your own first. These are model answers; yours may be worded differently.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    ForEach(Array(section.blocks.enumerated()), id: \.offset) { _, block in
                        BlockView(block: block)
                    }
                    if let unitID {
                        Divider()
                        let grade = store.todayGrade(unitID, source: source)
                        GradeBar(title: "How did you do?", selected: grade) { grade in
                            store.gradeUnit(unitID, grade, source: source)
                        }
                        if let grade {
                            Text(scheduleHint(for: grade, nextReview: store.nextReviewDay(unitID)))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(tint.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(tint.opacity(0.25)))
            }
        }
    }
}

enum AnswerKeyTitle {
    static func isDiscussion(_ title: String) -> Bool { title.lowercased().hasPrefix("discussion") }
}

struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.title
            configuration.icon
        }
    }
}
