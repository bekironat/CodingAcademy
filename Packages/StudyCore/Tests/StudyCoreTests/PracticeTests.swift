import Foundation
import MarkdownCore
import Testing
@testable import StudyCore

private let calendar: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Europe/Istanbul")!
    return c
}()

private let day1 = Day(year: 2026, month: 11, day: 2)

private func at(_ day: Day, hour: Int = 20) -> Date {
    calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: hour))!
}

private func unit(_ kind: TrackKind, _ n: Int, minutes: Int, language: String = "rust") -> StudyUnit {
    let track = Track(language: language, kind: kind)
    return StudyUnit(id: "\(track.id)/u\(n)", track: track, label: "\(n)", title: "Unit \(n)",
                     groupID: "\(track.id)/g", minutes: minutes, isReference: false, blocks: n..<(n + 1))
}

private func trackCatalog(_ kind: TrackKind, _ minutes: [Int], language: String = "rust") -> TrackCatalog {
    let track = Track(language: language, kind: kind)
    let units = minutes.enumerated().map { unit(kind, $0.offset + 1, minutes: $0.element, language: language) }
    return TrackCatalog(track: track, groups: [UnitGroup(id: "\(track.id)/g", label: "", title: "", unitIDs: units.map(\.id))],
                        units: units)
}

private func catalog(deepDive: [Int], interview: [Int], intro: [Int] = []) -> Catalog {
    Catalog(tracks: [trackCatalog(.intro, intro), trackCatalog(.interview, interview), trackCatalog(.deepDive, deepDive),
                     trackCatalog(.deepDive, deepDive, language: "csharp")])
}

private let lecture1 = "rust/deepDive/u1"
private let section1 = "rust/interview/u1"

private func learn(_ id: String, _ day: Day) -> StudyEvent { StudyEvent(unitID: id, kind: .learn, date: at(day)) }
private func review(_ id: String, _ day: Day) -> StudyEvent { StudyEvent(unitID: id, kind: .review, date: at(day)) }
private func grade(_ id: String, _ grade: RecallGrade, _ day: Day, source: RecallSource = .answers, item: String? = nil, hour: Int = 21) -> RecallEvent {
    RecallEvent(itemID: item ?? id, unitID: id, source: source, grade: grade, date: at(day, hour: hour))
}

@Suite struct RecallSchedulingTests {
    let planner = Planner(catalog: catalog(deepDive: [30, 30, 40], interview: [10, 8, 12]),
                          settings: PlanSettings(introFirst: false), calendar: calendar)

    private func reviews(on day: Day, _ events: [StudyEvent], _ recalls: [RecallEvent], planner: Planner? = nil) -> [String] {
        (planner ?? self.planner).plan(for: day, log: StudyLog(events: events, recalls: recalls, calendar: calendar))
            .items.filter { $0.kind == .review }.map(\.unitID)
    }

    @Test func lectureGradedGotItIsNotReviewed() {
        let events = [learn(lecture1, day1)]
        let recalls = [grade(lecture1, .got, day1)]
        for offset in 1...30 {
            #expect(!reviews(on: day1.adding(offset, calendar: calendar), events, recalls).contains(lecture1))
        }
    }

    @Test func ungradedLectureIsNotReviewed() {
        for offset in 1...10 {
            #expect(reviews(on: day1.adding(offset, calendar: calendar), [learn(lecture1, day1)], []).isEmpty)
        }
    }

    @Test func lectureGradedMissedComesBackTomorrow() {
        let events = [learn(lecture1, day1)]
        let recalls = [grade(lecture1, .missed, day1)]
        #expect(reviews(on: day1.adding(1, calendar: calendar), events, recalls) == [lecture1])
        // The review item belongs to the deep-dive track.
        let plan = planner.plan(for: day1.adding(1, calendar: calendar),
                                log: StudyLog(events: events, recalls: recalls, calendar: calendar))
        #expect(plan.items.first { $0.kind == .review }?.track == Track(language: "rust", kind: .deepDive))
    }

    @Test func lectureGradedPartlyRepeatsItsInterval() {
        let day2 = day1.adding(1, calendar: calendar)
        let events = [learn(lecture1, day1), review(lecture1, day2)]
        // Partly on day 1 → due on day 2. Reviewed (Got it) on day 2 → next interval, 4 days.
        let recalls = [grade(lecture1, .partly, day1)]
        #expect(reviews(on: day2, [learn(lecture1, day1)], recalls) == [lecture1])
        #expect(!reviews(on: day2.adding(3, calendar: calendar), events, recalls).contains(lecture1))
        #expect(reviews(on: day2.adding(4, calendar: calendar), events, recalls) == [lecture1])
    }

    @Test func otherSubjectsDontJoinTheReviews() {
        // The plan is for Rust; a C# lecture graded Missed waits until C# is the subject.
        let other = "csharp/deepDive/u1"
        let events = [learn(other, day1)]
        let recalls = [grade(other, .missed, day1)]
        #expect(reviews(on: day1.adding(1, calendar: calendar), events, recalls).isEmpty)
        let csharp = Planner(catalog: planner.catalog, settings: PlanSettings(language: "csharp", introFirst: false), calendar: calendar)
        #expect(reviews(on: day1.adding(1, calendar: calendar), events, recalls, planner: csharp) == [other])
    }

    @Test func partlyRepeatsTheIntervalAndMissedStartsOver() {
        let id = section1
        let day2 = day1.adding(1, calendar: calendar)
        let day6 = day2.adding(4, calendar: calendar)
        var events = [learn(id, day1), review(id, day2)]
        // Got it on day 2 (an ungraded review) → next review 4 days later, on day 6.
        #expect(reviews(on: day6, events, []) == [id])
        // Partly on day 6 → the 4-day interval again: due on day 10, not on day 16.
        events.append(review(id, day6))
        let partly = [grade(id, .partly, day6, source: .review)]
        #expect(!reviews(on: day6.adding(3, calendar: calendar), events, partly).contains(id))
        #expect(reviews(on: day6.adding(4, calendar: calendar), events, partly) == [id])
        // Missed on day 6 → back to the 1-day interval.
        let missed = [grade(id, .missed, day6, source: .review)]
        #expect(reviews(on: day6.adding(1, calendar: calendar), events, missed) == [id])
    }

    @Test func lowestGradeOfTheDayWins() {
        let events = [learn(lecture1, day1)]
        let recalls = [grade(lecture1, .got, day1, source: .exercise, item: "\(lecture1)#ex-1", hour: 20),
                       grade(lecture1, .missed, day1, source: .interview, item: "\(lecture1)#q-a", hour: 21),
                       grade(lecture1, .got, day1, hour: 22)]
        #expect(StudyLog(events: events, recalls: recalls, calendar: calendar).grade(of: lecture1, on: day1) == .missed)
        #expect(reviews(on: day1.adding(1, calendar: calendar), events, recalls) == [lecture1])
    }

    @Test func cardGradesDontScheduleTheLecture() {
        let recalls = [grade(lecture1, .missed, day1, source: .card, item: "\(lecture1)#card-size")]
        #expect(reviews(on: day1.adding(1, calendar: calendar), [learn(lecture1, day1)], recalls).isEmpty)
    }

    @Test func ungradedLogPlansAsBefore() {
        // Without grades the interview schedule is unchanged: 1 day, then 4 more.
        let id = section1
        let day2 = day1.adding(1, calendar: calendar)
        #expect(reviews(on: day2, [learn(id, day1)], []) == [id])
        let events = [learn(id, day1), review(id, day2)]
        for offset in 1...5 {
            #expect(reviews(on: day2.adding(offset, calendar: calendar), events, []).contains(id) == (offset >= 4))
        }
    }

    @Test func itemGradesKeepTheLastOfEachDay() {
        let card = "\(lecture1)#card-size"
        let recalls = [grade(lecture1, .missed, day1, source: .card, item: card, hour: 9),
                       grade(lecture1, .got, day1, source: .card, item: card, hour: 10)]
        let log = StudyLog(events: [], recalls: recalls, calendar: calendar)
        #expect(log.lastGrade(ofItem: card)?.grade == .got)
        #expect(log.itemGrades[card]?.count == 1)
        #expect(log.gradedItems(in: lecture1, source: .card) == [card])
    }
}

@Suite struct CardSchedulerTests {
    let scheduler = CardScheduler(calendar: calendar)

    private func card(_ n: Int, unit: String = lecture1) -> Flashcard {
        Flashcard(id: "\(unit)#card-\(n)", unitID: unit, term: [.text("Term \(n)")], definition: [.paragraph([.text("Def")])])
    }

    @Test func newCardsComeOnlyFromStudiedLectures() {
        let cards = [card(1), card(2), card(3, unit: "rust/deepDive/u2")]
        let log = StudyLog(events: [learn(lecture1, day1)], calendar: calendar)
        #expect(scheduler.session(from: cards, on: day1, log: log).map(\.id) == ["\(lecture1)#card-1", "\(lecture1)#card-2"])
        #expect(scheduler.dueCount(from: cards, on: day1, log: log) == (0, 2))
    }

    @Test func gradedCardsFollowTheirIntervals() {
        let cards = [card(1), card(2)]
        let recalls = [grade(lecture1, .got, day1, source: .card, item: "\(lecture1)#card-1"),
                       grade(lecture1, .missed, day1, source: .card, item: "\(lecture1)#card-2")]
        let log = StudyLog(events: [learn(lecture1, day1)], recalls: recalls, calendar: calendar)
        // Both were graded today, so neither is due today.
        #expect(scheduler.session(from: cards, on: day1, log: log).isEmpty)
        // Missed → 1 day. Got it on its first grade → the second interval (3 days).
        #expect(scheduler.session(from: cards, on: day1.adding(1, calendar: calendar), log: log).map(\.id) == ["\(lecture1)#card-2"])
        #expect(scheduler.session(from: cards, on: day1.adding(3, calendar: calendar), log: log).count == 2)
    }
}

/// The parsers, on small documents in both layouts each one accepts.
@Suite struct PracticeFormatTests {
    private func content(_ source: String, kind: TrackKind) -> TrackContent {
        CatalogBuilder.build(source, spec: .spec(for: Track(language: "test", kind: kind)))
    }

    private let lectures = """
    # Test Deep Dive

    ## Phase I — Basics

    <a id="lecture-01"></a>
    ### Lecture 01 — Layout

    Some text.

    #### Key definitions

    - **Size**: the number of bytes, padding included.
    - **DST (dynamically sized type)**: a type whose size is known only at runtime: `str`.
    - **Niche:** a bit pattern a type can never hold.
    - Not a definition, so not a card.

    #### How it works

    More text.

    <a id="lecture-02"></a>
    ### Lecture 02 — Headings

    #### Key definitions

    ##### Move

    A bitwise copy of the value's bytes.

    ##### Drop glue

    Code that drops a value.

    ```rust
    drop(x);
    ```

    #### Summary

    Done.
    """

    @Test func keyDefinitionsAsABulletList() throws {
        let content = content(lectures, kind: .deepDive)
        let unit = try #require(content.catalog.units.first { $0.id == "test/deepDive/lecture-01" })
        let cards = content.flashcards(in: unit)
        #expect(cards.map(\.termText) == ["Size", "DST (dynamically sized type)", "Niche"])
        #expect(cards[0].id == "test/deepDive/lecture-01#card-size")
        #expect(cards[0].definition == [.paragraph([.text("the number of bytes, padding included.")])])
        guard case .paragraph(let inlines)? = cards[1].definition.first else { Issue.record("no definition"); return }
        #expect(inlines.plainText == "a type whose size is known only at runtime: str.")
        #expect(cards[2].definition.first?.plainText == "a bit pattern a type can never hold.")
    }

    @Test func boldTermWithoutColonIsStillACard() throws {
        let source = """
        # Test Deep Dive

        ## Phase I — Basics

        <a id="lecture-01"></a>
        ### Lecture 01 — Variance

        #### Key definitions

        - **Covariant** in `T`: a subtype for `T` gives a subtype for the whole type.
        - **AOT (ahead-of-time)** vs **JIT (just-in-time)** compilation.
        - **Render thread** and **RHI thread**: the threads that build and submit GPU work.
        - **Invariant** — no subtyping either way.
        - Plain text, so not a card.
        """
        let content = content(source, kind: .deepDive)
        let unit = try #require(content.catalog.units.first { $0.id == "test/deepDive/lecture-01" })
        let cards = content.flashcards(in: unit)
        #expect(cards.map(\.termText) == ["Covariant", "AOT (ahead-of-time)", "Render thread", "Invariant"])
        #expect(cards.map(\.id) == [
            "test/deepDive/lecture-01#card-covariant",
            "test/deepDive/lecture-01#card-aot-ahead-of-time",
            "test/deepDive/lecture-01#card-render-thread",
            "test/deepDive/lecture-01#card-invariant",
        ])
        #expect(cards[0].definition.first?.plainText == "in T: a subtype for T gives a subtype for the whole type.")
        #expect(cards[1].definition.first?.plainText == "vs JIT (just-in-time) compilation.")
        #expect(cards[2].definition.first?.plainText == "and RHI thread: the threads that build and submit GPU work.")
        #expect(cards[3].definition.first?.plainText == "no subtyping either way.")
    }

    @Test func keyDefinitionsAsHeadings() throws {
        let content = content(lectures, kind: .deepDive)
        let unit = try #require(content.catalog.units.first { $0.id == "test/deepDive/lecture-02" })
        let cards = content.flashcards(in: unit)
        #expect(cards.map(\.termText) == ["Move", "Drop glue"])
        #expect(cards[1].definition.count == 2, "the code block belongs to the definition")
        #expect(content.flashcards.count == 5)
    }

    @Test func cardExamplesMatchCards() throws {
        let source = """
        ## lecture-01

        ### Size

        ```rust
        assert_eq!(std::mem::size_of::<u16>(), 2);
        ```

        ### Nothing

        Text.

        ## lecture-02

        ### Move

        A diagram.

        ### Move

        Again.

        ## lecture-99

        ### Size

        Lost.
        """
        var content = content(lectures, kind: .deepDive)
        let problems = content.attachCardExamples(source)
        #expect(problems.count == 3, "\(problems)")     // no such card, duplicate, unknown lecture
        #expect(content.cardExamples.count == 2)
        let size = try #require(content.flashcards.first { $0.termText == "Size" })
        guard case .codeBlock(let language, _)? = size.example.first else { Issue.record("no example"); return }
        #expect(language == "rust")
    }

    @Test func exerciseFormatParses() throws {
        let source = """
        ## lecture-01

        ### Predict the output

        ```rust
        println!("{}", std::mem::size_of::<u16>());
        ```

        - [ ] 1
        - [x] 2
        - [ ] 4

        `u16` is two bytes.

        ### Broken

        - [ ] a
        - [ ] b

        ## lecture-999

        ### Lost

        - [x] a
        - [ ] b
        """
        let (set, problems) = ExerciseSet.parse(source, content: content(lectures, kind: .deepDive))
        let exercises = set.exercises(in: "test/deepDive/lecture-01")
        #expect(exercises.count == 1)
        let exercise = try #require(exercises.first)
        #expect(exercise.id == "test/deepDive/lecture-01#ex-1")
        #expect(exercise.correctIndex == 1)
        #expect(exercise.options.count == 3)
        #expect(exercise.stem.count == 1)
        #expect(exercise.explanation.count == 1)
        #expect(problems.count == 2)
    }

    @Test func interviewQuestionsWithDetailsAnswers() throws {
        let source = """
        # Test Interview Guide

        ## Part I — Core

        ### 1. Ownership

        #### What is ownership?

        <details>
        <summary>Answer</summary>

        Every value has one owner.

        </details>

        #### What does this print, and why?

        ```rust
        let v = vec![1];
        ```

        <details>
        <summary>Answer</summary>

        It doesn't compile.

        - Fix one
        - Fix two

        </details>

        #### Not answered yet

        ### 2. Borrowing

        #### What is ownership?

        <details>
        <summary>Answer</summary>

        Asked again in another section.

        </details>
        """
        let content = content(source, kind: .interview)
        let questions = content.interviewQuestions
        #expect(questions.map(\.promptText) == ["What is ownership?", "What does this print, and why?", "What is ownership?"])
        #expect(questions[0].id == "test/interview/ownership#q-what-is-ownership")
        #expect(questions[0].stem.isEmpty)
        #expect(questions[0].answer == [.paragraph([.text("Every value has one owner.")])])
        #expect(questions[1].stem.count == 1)
        #expect(questions[1].answer.count == 2)
        #expect(Set(questions.map(\.id)).count == 3)
    }

    @Test func boldQuestionsStillWork() {
        let source = """
        # Test

        ## Part I — Q&A

        ### 1. Concurrency

        **Does await block the thread?** No. It suspends the task.

        **What is an actor?**
        A reference type that serialises access to its state.
        """
        let questions = content(source, kind: .interview).interviewQuestions
        #expect(questions.map(\.promptText) == ["Does await block the thread?", "What is an actor?"])
        #expect(questions.first?.answer.first?.plainText.hasPrefix("No. It suspends the task") == true)
    }
}

/// Runs against the bundled content of every subject.
@Suite struct PracticeContentTests {
    let manifest = try! Fixtures.manifest.get()

    @Test func everyLectureHasFlashcards() throws {
        for language in manifest.languages {
            let content = try Fixtures.content(language.id, .deepDive)
            for lecture in content.catalog.units where lecture.label.hasPrefix("Lecture") {
                #expect(content.flashcards(in: lecture).count >= 3, "\(lecture.id) has too few key definitions")
            }
            let cards = content.flashcards
            #expect(cards.count >= 40, "\(language.id) has \(cards.count) cards")
            #expect(Set(cards.map(\.id)).count == cards.count, "\(language.id): card IDs must be unique")
            #expect(cards.allSatisfy { !$0.definition.isEmpty && !$0.termText.isEmpty })
        }
        let rust = try Fixtures.content("rust", .deepDive).flashcards
        #expect(rust.first?.unitID == "rust/deepDive/lecture-01")
        #expect(rust.first?.termText == "Size")
        #expect(rust.first?.id == "rust/deepDive/lecture-01#card-size")
    }

    @Test func interviewQuestionsComeWithAnswers() throws {
        for language in manifest.languages {
            let questions = try Fixtures.content(language.id, .interview).interviewQuestions
            #expect(questions.count >= 50, "\(language.id) has \(questions.count) questions")
            #expect(Set(questions.map(\.id)).count == questions.count, "\(language.id): question IDs must be unique")
            #expect(questions.allSatisfy { !$0.answer.isEmpty && $0.promptText.count > 3 })
            // The answer is the inside of the <details> block, never the block itself.
            #expect(!questions.contains { $0.answer.contains { if case .details = $0 { true } else { false } } })
        }
        let rust = try Fixtures.content("rust", .interview).interviewQuestions
        let first = try #require(rust.first)
        #expect(first.promptText == "What is ownership in Rust, and what problem does it solve?")
        #expect(first.answer.first?.plainText.hasPrefix("Every value has exactly one owner") == true)
        let print = try #require(rust.first { $0.promptText == "What does this print, and why?" })
        guard case .codeBlock(let language, _)? = print.stem.first else { Issue.record("no code with the question"); return }
        #expect(language == "rust")
    }

    @Test(arguments: [("rust", 56), ("csharp", 68), ("unity", 72), ("unreal", 73), ("godot", 73)])
    func deepDiveCardAndExerciseCounts(_ language: String, cards: Int) throws {
        let info = try #require(manifest.language(language))
        var content = try Fixtures.content(language, .deepDive)
        #expect(content.flashcards.count == cards)
        let file = try #require(info.file(for: .deepDive))
        let path = try #require(file.exercises)
        _ = content.attachExercises(try Fixtures.load(path + ".md"))
        #expect(content.exercises.all.count == 26)
    }

    @Test func deepDivesDeclareExercisesAndCardExamples() {
        for language in manifest.languages {
            let file = language.file(for: .deepDive)
            #expect(file?.exercises == "\(language.id)/deep-dive-exercises")
            #expect(file?.cardExamples == "\(language.id)/deep-dive-card-examples")
        }
    }

    /// The exercises and card-examples files are optional: each is checked when it exists.
    @Test(arguments: try! Fixtures.manifest.get().languages.map(\.id))
    func exercisesAndCardExamplesParseCleanly(_ language: String) throws {
        let info = try #require(manifest.language(language))
        var content = try Fixtures.content(language, .deepDive)
        let file = try #require(info.file(for: .deepDive))
        let lectures = content.catalog.units.filter { $0.label.hasPrefix("Lecture") }

        if let path = file.exercises, let source = try? Fixtures.load(path + ".md") {
            let problems = content.attachExercises(source)
            #expect(problems.isEmpty, "\(path): \(problems)")
            let set = content.exercises
            for lecture in lectures {
                #expect(set.exercises(in: lecture.id).count >= 2, "\(lecture.id) has too few exercises")
            }
            #expect(set.all.allSatisfy { $0.options.count >= 2 && $0.options.indices.contains($0.correctIndex) })
            // Answers shouldn't all be in the same position.
            let positions = Dictionary(grouping: set.all, by: \.correctIndex).mapValues(\.count)
            #expect(positions.count >= 3, "\(path): \(positions)")
        }

        if let path = file.cardExamples, let source = try? Fixtures.load(path + ".md") {
            let problems = content.attachCardExamples(source)
            #expect(problems.isEmpty, "\(path): \(problems)")
            let missing = content.flashcards.filter(\.example.isEmpty).map(\.id)
            #expect(missing.isEmpty, "\(path): cards without an example: \(missing)")
        }
    }

    @Test func missingPracticeFilesLeaveTheTrackUsable() throws {
        var content = try Fixtures.content("rust", .deepDive)
        #expect(content.attachExercises("").isEmpty)
        #expect(content.exercises.isEmpty)
        #expect(content.attachCardExamples("").isEmpty)
        #expect(content.cardExamples.count == 0)
        #expect(content.flashcards.allSatisfy { $0.example.isEmpty })
    }

    @Test func referencedDocumentsAreRawMarkdown() throws {
        var urls: [URL] = []
        for language in manifest.languages {
            for track in language.trackList {
                urls += try Fixtures.content(language.id, track.kind).referencedDocuments
            }
        }
        #expect(urls.allSatisfy { $0.scheme == "https" && $0.fragment == nil })
    }
}
