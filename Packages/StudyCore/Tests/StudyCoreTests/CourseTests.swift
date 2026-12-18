import Foundation
import Testing
@testable import StudyCore

/// A small subject: an introduction with two parts of two lessons and a deep dive with two phases.
enum CourseFixtures {
    static let intro = """
    # Demo from Zero

    ## Part I — Basics

    <a id="lesson-01"></a>
    ### Lesson 01 — One

    Words words words.

    <a id="lesson-02"></a>
    ### Lesson 02 — Two

    Words words words.

    ## Part II — More

    <a id="lesson-03"></a>
    ### Lesson 03 — Three

    Words words words.

    <a id="lesson-04"></a>
    ### Lesson 04 — Four

    Words words words.
    """

    static let deepDive = """
    # Demo Deep Dive

    ## Phase I — Inside

    <a id="lecture-01"></a>
    ### Lecture 01 — Inside one

    Words.

    ## Phase II — Outside

    <a id="lecture-02"></a>
    ### Lecture 02 — Outside one

    Words.
    """

    static let interview = """
    # Demo Interview

    ## Part I — Questions

    ### 1. First section

    **Q1. Why?**

    ### 2. Second section

    **Q2. How?**
    """

    static let placement = """
    # Demo Placement Quiz

    ## Areas

    - deepDive Phase II: systems
    - intro Part I: core

    ## Questions

    ### b1
    Level 1 · intro/lesson-01

    Pick A.

    - [x] A
    - [ ] B
    - [ ] C

    Because.

    ### b2
    Level 2 · intro/lesson-02

    Pick A.

    - [x] A
    - [ ] B
    - [ ] C

    ### b3
    Level 3 · intro/lesson-02, intro/lesson-01

    Explain it.

    **Model answer**

    The answer.

    ### m1
    Level 1 · intro/lesson-03

    Pick A.

    - [x] A
    - [ ] B
    - [ ] C

    ### m2
    Level 2 · intro/lesson-04

    Pick A.

    - [x] A
    - [ ] B
    - [ ] C

    ### m3
    Level 3 · intro/lesson-04

    Pick A.

    - [x] A
    - [ ] B
    - [ ] C

    ### d1
    Level 1 · deepDive/lecture-01

    Pick A.

    - [x] A
    - [ ] B
    - [ ] C

    ### d2
    Level 2 · deepDive/lecture-02

    Pick A.

    - [x] A
    - [ ] B
    - [ ] C
    """

    static var catalog: Catalog {
        Catalog(tracks: [
            CatalogBuilder.build(intro, spec: .spec(for: Track(language: "demo", kind: .intro))).catalog,
            CatalogBuilder.build(deepDive, spec: .spec(for: Track(language: "demo", kind: .deepDive))).catalog,
            CatalogBuilder.build(interview, spec: .spec(for: Track(language: "demo", kind: .interview))).catalog,
        ])
    }

    static var bank: PlacementBank {
        let (bank, problems) = PlacementBank.parse(placement, subject: "demo", catalog: catalog)
        precondition(problems.isEmpty, "\(problems)")
        return bank
    }

    static let day = Day(year: 2026, month: 12, day: 18)

    static func quiz(start: PlacementLevel, max: Int? = nil, known: [String: AreaOutcome] = [:]) -> PlacementQuiz {
        let bank = bank
        let starts = Dictionary(uniqueKeysWithValues: bank.areas.map { ($0.id, start) })
        return PlacementQuiz(banks: [bank], areas: bank.areas, startLevels: starts, known: known,
                             maxQuestions: max, seed: 7, day: day)
    }
}

@Suite struct PlacementBankTests {
    @Test func parsesAreasQuestionsAndTags() throws {
        let bank = CourseFixtures.bank
        #expect(bank.areas.map(\.label) == ["Part I", "Part II", "Phase I", "Phase II"])
        #expect(bank.areas[0].focus == ["core"])
        #expect(bank.areas[3].focus == ["systems"])
        #expect(bank.questions.count == 8)
        let b3 = try #require(bank.questions.first { $0.id == "demo/placement/b3" })
        #expect(b3.kind == .shortAnswer)
        #expect(b3.level == .advanced)
        #expect(b3.unitIDs == ["demo/intro/lesson-02", "demo/intro/lesson-01"])
        #expect(b3.areaID == bank.areas[0].id)
        let b1 = try #require(bank.questions.first { $0.id == "demo/placement/b1" })
        #expect(b1.kind == .choice)
        #expect(b1.correctIndex == 0)
        #expect(b1.options.count == 3)
        #expect(!b1.explanation.isEmpty)
    }

    @Test func reportsProblems() {
        let source = """
        ## Areas
        - intro Part IX: systems

        ## Questions

        ### x1
        Level 4 · intro/lesson-01

        ### x2
        Level 1 · intro/lesson-99

        Q?

        - [x] A
        - [ ] B
        - [ ] C

        ### x3
        Level 1 · intro/lesson-01

        Q?

        - [x] A
        - [x] B
        - [ ] C

        ### x4
        Level 1 · intro/lesson-01

        No options and no answer.
        """
        let (bank, problems) = PlacementBank.parse(source, subject: "demo", catalog: CourseFixtures.catalog)
        #expect(bank.questions.isEmpty)
        #expect(problems.count == 6, "\(problems)")
    }
}

@Suite struct PlacementQuizTests {
    typealias F = CourseFixtures

    @Test func rightAtWorkingThenAdvancedIsSolid() throws {
        var quiz = F.quiz(start: .working)
        let first = try #require(quiz.current)
        #expect(first.level == .working)
        #expect(first.areaID == F.bank.areas[0].id)
        quiz.answer(.right)
        let followUp = try #require(quiz.current)
        #expect(followUp.areaID == first.areaID)
        #expect(followUp.level == .advanced)
        quiz.answer(.right)
        #expect(quiz.outcomes[first.areaID]?.result == .solid)
        #expect(Set(quiz.outcomes[first.areaID]?.creditedUnits ?? []) == ["demo/intro/lesson-01", "demo/intro/lesson-02"])
    }

    @Test func wrongAtWorkingThenRightAtBasicIsShaky() throws {
        var quiz = F.quiz(start: .working)
        let area = try #require(quiz.current).areaID
        quiz.answer(.wrong)
        #expect(quiz.current?.level == .basic)
        quiz.answer(.right)
        #expect(quiz.outcomes[area]?.result == .shaky)
    }

    @Test func wrongTwiceIsNew() throws {
        var quiz = F.quiz(start: .working)
        let area = try #require(quiz.current).areaID
        quiz.answer(.wrong)
        quiz.answer(.wrong)
        #expect(quiz.outcomes[area]?.result == .new)
    }

    @Test func partlyIsShaky() throws {
        var quiz = F.quiz(start: .advanced)
        let question = try #require(quiz.current)
        #expect(question.kind == .shortAnswer)
        quiz.answer(.partly)
        #expect(quiz.outcomes[question.areaID]?.result == .shaky)
    }

    @Test func newAreasInOneTrackDontSkipAnotherTrack() throws {
        var quiz = F.quiz(start: .basic)
        quiz.answer(.wrong)   // Part I, basic
        quiz.answer(.wrong)   // Part II, basic
        // The deep dive is another track: it's still asked.
        let next = try #require(quiz.current)
        #expect(next.areaID == F.bank.areas[2].id)
    }

    @Test func skippingASubjectMakesItNewAndEndsTheQuiz() {
        var quiz = F.quiz(start: .working)
        quiz.skipSubject("demo")
        #expect(quiz.isFinished)
        #expect(quiz.outcomes.values.allSatisfy { $0.result == .new && $0.inferred })
    }

    @Test func budgetLimitsFollowUps() throws {
        // Four areas and four questions: no room for follow-ups.
        var quiz = F.quiz(start: .working, max: 4)
        var asked = 0
        while !quiz.isFinished {
            quiz.answer(.right)
            asked += 1
        }
        #expect(asked == 4)
        #expect(quiz.outcomes.values.allSatisfy { $0.result == .shaky })
    }

    @Test func knownResultsAreNotAskedAgain() throws {
        let bank = F.bank
        let known = [bank.areas[0].id: AreaOutcome(areaID: bank.areas[0].id, result: .solid, day: F.day)]
        let quiz = F.quiz(start: .working, known: known)
        #expect(quiz.current?.areaID == bank.areas[1].id)
        #expect(quiz.outcomes[bank.areas[0].id]?.result == .solid)
    }

    @Test func sameSeedSameQuestions() {
        let a = F.quiz(start: .working)
        let b = F.quiz(start: .working)
        #expect(a.current?.id == b.current?.id)
    }

    @Test func defaultLengthStaysShort() {
        #expect(PlacementQuiz.defaultLength(areas: 0) == 0)
        #expect(PlacementQuiz.defaultLength(areas: 2) == 4)
        #expect(PlacementQuiz.defaultLength(areas: 9) == 13)
        #expect(PlacementQuiz.defaultLength(areas: 30) == 24)
    }
}

@Suite struct CourseBuilderTests {
    typealias F = CourseFixtures

    @Test func splitFollowsTheResult() {
        let area = PlacementArea(id: "a", subject: "demo", kind: .intro, label: "Part I", title: "", focus: [],
                                 unitIDs: ["u1", "u2", "u3", "u4"])
        func outcome(_ result: AreaResult, credited: [String] = []) -> AreaOutcome {
            AreaOutcome(areaID: "a", result: result, creditedUnits: credited, day: F.day)
        }
        #expect(CourseBuilder.split(area, outcome: outcome(.new)).required == ["u1", "u2", "u3", "u4"])
        #expect(CourseBuilder.split(area, outcome: outcome(.shaky)) == (["u3", "u4"], ["u1", "u2"]))
        #expect(CourseBuilder.split(area, outcome: outcome(.solid)).required.isEmpty)
        #expect(CourseBuilder.split(area, outcome: outcome(.shaky, credited: ["u4"])) == (["u3"], ["u1", "u2", "u4"]))
        #expect(CourseBuilder.split(area, outcome: nil).required.count == 4)
    }

    @Test func focusTagLimitsAreas() {
        let bank = F.bank
        // Systems: only areas tagged systems or core.
        let systems = CourseRequest.areas(of: bank, goal: .systems).map(\.label)
        #expect(systems == ["Part I", "Phase II"])
        // No backend tags in this bank: every area of the goal's tracks counts.
        #expect(CourseRequest.areas(of: bank, goal: .backend).count == 4)
        // Interview uses the introduction and the interview guide.
        #expect(CourseRequest.areas(of: bank, goal: .refresh).map(\.kind) == [.intro, .intro])
    }

    @Test func buildsPathWithOptionalReviews() {
        let bank = F.bank
        let outcomes: [String: AreaOutcome] = [
            bank.areas[0].id: AreaOutcome(areaID: bank.areas[0].id, result: .solid, day: F.day),
            bank.areas[1].id: AreaOutcome(areaID: bank.areas[1].id, result: .shaky, day: F.day),
        ]
        let request = CourseRequest(goal: .fillGaps, subjects: ["demo"], dailyMinutes: 30)
        let course = CourseBuilder.build(request: request, banks: ["demo": bank], outcomes: outcomes, answers: [],
                                         catalog: F.catalog, startDay: F.day, id: "c1")
        #expect(course.path == ["demo/intro/lesson-04", "demo/deepDive/lecture-01", "demo/deepDive/lecture-02"])
        #expect(course.optional == ["demo/intro/lesson-01", "demo/intro/lesson-02", "demo/intro/lesson-03"])
        #expect(course.outcomes.count == 2)
    }

    @Test func interviewGoalAddsTheInterviewGuide() {
        let request = CourseRequest(goal: .interview, subjects: ["demo"])
        let course = CourseBuilder.build(request: request, banks: ["demo": F.bank], outcomes: [:], answers: [],
                                         catalog: F.catalog, startDay: F.day)
        #expect(course.path.suffix(2).allSatisfy { $0.hasPrefix("demo/interview/") })
        #expect(!course.path.contains { $0.hasPrefix("demo/deepDive/") })
    }

    @Test func subjectsAreInterleaved() {
        // A second subject with the same content under another ID.
        let other = Catalog(tracks: F.catalog.tracks.map { track in
            var copy = track
            copy.track.language = "other"
            copy.units = copy.units.map { unit in
                var u = unit
                u.id = unit.id.replacingOccurrences(of: "demo/", with: "other/")
                u.track.language = "other"
                return u
            }
            copy.groups = copy.groups.map { group in
                var g = group
                g.id = group.id.replacingOccurrences(of: "demo/", with: "other/")
                g.unitIDs = group.unitIDs.map { $0.replacingOccurrences(of: "demo/", with: "other/") }
                return g
            }
            return copy
        })
        let catalog = Catalog(tracks: F.catalog.tracks + other.tracks)
        let banks = ["demo": PlacementBank.parse(F.placement, subject: "demo", catalog: catalog).bank,
                     "other": PlacementBank.parse(F.placement, subject: "other", catalog: catalog).bank]
        let request = CourseRequest(goal: .fillGaps, subjects: ["demo", "other"])
        let course = CourseBuilder.build(request: request, banks: banks, outcomes: [:], answers: [], catalog: catalog, startDay: F.day)
        #expect(course.path.count == 12)
        #expect(course.path[0].hasPrefix("demo/"))
        #expect(course.path[1].hasPrefix("other/"))
    }

    @Test func suggestsSubjectsFromTheManifest() {
        func info(_ id: String, _ goals: [String]) -> LanguageInfo {
            LanguageInfo(id: id, name: id, systemImage: "", color: "", version: nil, tracks: [], goals: goals)
        }
        let manifest = ContentManifest(languages: [info("rust", ["systems", "switch"]), info("swift", []),
                                                   info("cs", ["interview", "systems"])])
        #expect(CourseGoal.systems.suggestedSubjects(known: [], manifest: manifest) == ["rust", "cs"])
        #expect(CourseGoal.interview.suggestedSubjects(known: ["swift"], manifest: manifest) == ["swift", "cs"])
        #expect(CourseGoal.switchLanguage.suggestedSubjects(known: ["swift"], manifest: manifest) == ["rust"])
        #expect(CourseGoal.refresh.suggestedSubjects(known: ["swift", "python"], manifest: manifest) == ["swift"])
    }

    @Test func startLevelsFollowBackground() {
        let bank = F.bank
        let senior = CourseRequest(known: ["demo"], experience: .moreThanSeven).startLevels(for: bank.areas)
        #expect(senior[bank.areas[0].id] == .advanced)
        #expect(senior[bank.areas[2].id] == .working)
        let beginner = CourseRequest(experience: .none).startLevels(for: bank.areas)
        #expect(beginner.values.allSatisfy { $0 == .basic })
        let switcher = CourseRequest(known: ["swift"], experience: .oneToThree).startLevels(for: bank.areas)
        #expect(switcher[bank.areas[0].id] == .working)
        #expect(switcher[bank.areas[2].id] == .basic)
    }
}

@Suite struct CourseSchedulerTests {
    typealias F = CourseFixtures

    func course(minutes: Int, target: Day? = nil) -> Course {
        let request = CourseRequest(goal: .fillGaps, subjects: ["demo"], dailyMinutes: minutes, targetDay: target)
        return CourseBuilder.build(request: request, banks: ["demo": F.bank], outcomes: [:], answers: [],
                                   catalog: F.catalog, startDay: F.day, id: "c")
    }

    func date(_ day: Day) -> Date { day.startDate().addingTimeInterval(3600 * 10) }

    @Test func plansNextUnitsAndSkipsStudiedOnes() {
        let course = course(minutes: 4)
        let scheduler = CourseScheduler(catalog: F.catalog)
        let first = scheduler.plan(for: course, day: F.day, log: StudyLog(events: []))
        #expect(first.items.first?.unitID == "demo/intro/lesson-01")
        // Lesson 01 studied elsewhere (the daily plan or another course) yesterday: it's skipped.
        let log = StudyLog(events: [StudyEvent(unitID: "demo/intro/lesson-01", kind: .learn, date: date(F.day.adding(-1)))])
        let plan = scheduler.plan(for: course, day: F.day, log: log)
        #expect(plan.items.first?.unitID == "demo/intro/lesson-02")
    }

    @Test func pausedCoursePlansNothing() {
        var course = course(minutes: 30)
        course.isPaused = true
        #expect(CourseScheduler(catalog: F.catalog).plan(for: course, day: F.day, log: StudyLog(events: [])).items.isEmpty)
    }

    @Test func alwaysAtLeastOneUnit() {
        let plan = CourseScheduler(catalog: F.catalog).plan(for: course(minutes: 1), day: F.day, log: StudyLog(events: []))
        #expect(plan.items.filter { $0.kind == .learn }.count == 1)
    }

    @Test func forecastComparesWithTarget() throws {
        let course = course(minutes: 2, target: F.day)
        let forecast = CourseScheduler(catalog: F.catalog).forecast(for: course, today: F.day, log: StudyLog(events: []))
        #expect(forecast.totalUnits == 6)
        #expect(forecast.doneUnits == 0)
        #expect(forecast.finishDay != nil)
        #expect(try #require(forecast.daysBehind) > 0)
    }

    @Test func overlapAndRecentOutcomes() {
        let a = course(minutes: 30)
        var b = a
        b.id = "other"
        b.path = Array(a.path.prefix(2))
        #expect(CourseScheduler.overlap(a, with: [b]) == Set(a.path.prefix(2)))
        var old = a
        old.outcomes = [AreaOutcome(areaID: "x", result: .solid, day: F.day.adding(-40))]
        var recent = a
        recent.outcomes = [AreaOutcome(areaID: "y", result: .shaky, day: F.day.adding(-3)),
                           AreaOutcome(areaID: "z", result: .new, inferred: true, day: F.day)]
        let reused = CourseScheduler.recentOutcomes([old, recent], today: F.day)
        #expect(Set(reused.keys) == ["y"])
    }
}

/// The real placement banks: every subject in the manifest has one, it parses cleanly, and every
/// area it measures can be asked at each level.
@Suite struct PlacementContentTests {
    let manifest = try! Fixtures.manifest.get()

    func catalog(_ language: LanguageInfo) throws -> Catalog {
        Catalog(tracks: try language.trackList.map { try Fixtures.content(language.id, $0.kind).catalog })
    }

    @Test func everySubjectHasACleanBank() throws {
        for language in manifest.languages {
            let path = try #require(language.placement, "\(language.id) has no placement quiz")
            let (bank, problems) = PlacementBank.parse(try Fixtures.load(path + ".md"), subject: language.id,
                                                       catalog: try catalog(language))
            #expect(problems.isEmpty, "\(language.id): \(problems)")
            #expect(bank.questions.count >= 40, "\(language.id) has only \(bank.questions.count) questions")
            for area in bank.areas where area.kind == .intro {
                for level in PlacementLevel.allCases {
                    #expect(!bank.questions(in: area.id, level: level).isEmpty,
                            "\(language.id) \(area.label) has no \(level.title) question")
                }
            }
            for area in bank.areas {
                #expect(bank.hasQuestions(in: area.id), "\(language.id) \(area.displayTitle) has no questions")
            }
            let short = bank.questions.filter { $0.kind == .shortAnswer }.count
            #expect(short * 3 <= bank.questions.count, "\(language.id): too many short answers")
        }
    }

    @Test func everyGoalFindsAreas() throws {
        for language in manifest.languages {
            let path = try #require(language.placement)
            let bank = PlacementBank.parse(try Fixtures.load(path + ".md"), subject: language.id,
                                           catalog: try catalog(language)).bank
            for goal in CourseGoal.allCases where goal.tracks.contains(.intro) {
                #expect(!CourseRequest.areas(of: bank, goal: goal).isEmpty, "\(language.id) \(goal)")
            }
        }
    }
}
