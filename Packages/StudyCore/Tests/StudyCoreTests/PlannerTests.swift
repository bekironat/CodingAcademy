import Foundation
import Testing
@testable import StudyCore

private let calendar: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Europe/Istanbul")!
    return c
}()

private func track(_ kind: TrackKind, _ language: String = "rust") -> Track { Track(language: language, kind: kind) }

private func id(_ kind: TrackKind, _ n: Int, _ language: String = "rust") -> String { "\(language)/\(kind.rawValue)/u\(n)" }

private func units(_ kind: TrackKind, _ minutes: [Int], language: String = "rust") -> TrackCatalog {
    let t = track(kind, language)
    let list = minutes.enumerated().map { offset, m in
        StudyUnit(id: id(kind, offset + 1, language), track: t, label: "\(offset + 1)", title: "Unit \(offset + 1)",
                  groupID: "\(t.id)/g", minutes: m, isReference: kind == .cheatsheet, blocks: offset..<(offset + 1))
    }
    return TrackCatalog(track: t, groups: [UnitGroup(id: "\(t.id)/g", label: "", title: "", unitIDs: list.map(\.id))], units: list)
}

private func catalog(intro: [Int] = [], deepDive: [Int] = [], interview: [Int] = [], cheatsheet: [Int] = [5, 5],
                     extra: [TrackCatalog] = []) -> Catalog {
    Catalog(tracks: [units(.intro, intro), units(.cheatsheet, cheatsheet), units(.interview, interview),
                     units(.deepDive, deepDive)] + extra)
}

private let shared = PlanSettings(introFirst: false)

private let day1 = Day(year: 2026, month: 11, day: 2)

private func at(_ day: Day, hour: Int = 20) -> Date {
    calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: hour))!
}

private func learn(_ id: String, _ day: Day) -> StudyEvent { StudyEvent(unitID: id, kind: .learn, date: at(day)) }
private func review(_ id: String, _ day: Day) -> StudyEvent { StudyEvent(unitID: id, kind: .review, date: at(day)) }
private let empty = StudyLog(events: [], calendar: calendar)

@Suite struct PlannerTests {
    @Test func introductionFirstGetsTheWholeDay() {
        let planner = Planner(catalog: catalog(intro: [20, 20, 20, 20], deepDive: [30], interview: [10]),
                              settings: .default, calendar: calendar)
        let plan = planner.plan(for: day1, log: empty)
        #expect(plan.items(.intro, .learn).map(\.unitID) == [id(.intro, 1), id(.intro, 2), id(.intro, 3)])
        #expect(plan.items(.deepDive, .learn).isEmpty)
        #expect(plan.items(.interview, .learn).isEmpty)
        #expect(plan.plannedMinutes == 60)
    }

    @Test func withoutIntroductionFirstTheHourIsShared() {
        let planner = Planner(catalog: catalog(intro: [10, 10, 10, 10, 10], deepDive: [20, 20], interview: [5, 5, 5, 5, 5]),
                              settings: shared, calendar: calendar)
        let plan = planner.plan(for: day1, log: empty)
        // 60 new minutes: intro 24, deep dive 21, interview fills the remaining 20.
        #expect(plan.items(.intro, .learn).count == 2)
        #expect(plan.items(.deepDive, .learn).count == 1)
        #expect(plan.items(.interview, .learn).count == 4)
        #expect(plan.plannedMinutes == 60)
        #expect(!plan.items.contains { $0.track.kind == .cheatsheet }, "the cheat sheet is never scheduled")
    }

    @Test func longLectureLeavesLessForTheLastTrackButNotNone() {
        let planner = Planner(catalog: catalog(deepDive: [55], interview: [10, 8]), settings: shared, calendar: calendar)
        let plan = planner.plan(for: day1, log: empty)
        #expect(plan.items(.deepDive, .learn).map(\.unitID) == [id(.deepDive, 1)])
        #expect(plan.items(.interview, .learn).map(\.unitID) == [id(.interview, 1)])
    }

    @Test func finishedIntroductionHandsItsTimeToTheOthers() {
        let events = (1...2).map { learn(id(.intro, $0), day1) }
        let planner = Planner(catalog: catalog(intro: [10, 10], deepDive: [30, 30, 30], interview: [10, 10, 10, 10]),
                              settings: .default, calendar: calendar)
        let plan = planner.plan(for: day1.adding(1, calendar: calendar), log: StudyLog(events: events, calendar: calendar))
        // 60 minutes split 35:25 between deep dive and interview.
        #expect(plan.items(.intro, .learn).isEmpty)
        #expect(plan.items(.deepDive, .learn).count == 1)
        #expect(plan.items(.interview, .learn).count == 3)
    }

    @Test func planStaysPutWhileYouWork() {
        let planner = Planner(catalog: catalog(intro: [20, 20, 20, 20]), settings: .default, calendar: calendar)
        let before = planner.plan(for: day1, log: empty)
        let log = StudyLog(events: [learn(id(.intro, 1), day1)], calendar: calendar)
        let after = planner.plan(for: day1, log: log)
        #expect(after.items.map(\.id) == before.items.map(\.id))
        #expect(after.doneCount == 1)
        #expect(!after.isComplete)
        #expect(after.doneMinutes == 20)
    }

    @Test func studyingAheadShowsAsExtra() {
        let planner = Planner(catalog: catalog(intro: [30, 30, 30, 30]), settings: .default, calendar: calendar)
        let log = StudyLog(events: [learn(id(.intro, 4), day1)], calendar: calendar)
        let plan = planner.plan(for: day1, log: log)
        #expect(plan.extras.map(\.unitID) == [id(.intro, 4)])
        let tomorrow = planner.plan(for: day1.adding(1, calendar: calendar), log: log)
        #expect(!tomorrow.items.contains { $0.unitID == id(.intro, 4) })
    }

    @Test func interviewSectionsComeBackOnSchedule() {
        let planner = Planner(catalog: catalog(interview: [10, 8, 12, 15, 5]), settings: shared, calendar: calendar)
        let day2 = day1.adding(1, calendar: calendar)
        var events = [learn(id(.interview, 1), day1)]
        let plan2 = planner.plan(for: day2, log: StudyLog(events: events, calendar: calendar))
        let reviews = plan2.items.filter { $0.kind == .review }
        #expect(reviews.map(\.unitID) == [id(.interview, 1)])
        #expect(reviews.first?.minutes == 3)

        events.append(review(id(.interview, 1), day2))
        // The second review is four days after the first.
        for offset in 2...5 {
            let p = planner.plan(for: day1.adding(offset, calendar: calendar), log: StudyLog(events: events, calendar: calendar))
            #expect(p.items.filter { $0.kind == .review }.isEmpty == (offset < 5), "day +\(offset)")
        }
    }

    @Test func introductionLessonsAreNotReviewed() {
        let planner = Planner(catalog: catalog(intro: [10, 10, 10]), settings: .default, calendar: calendar)
        let log = StudyLog(events: [learn(id(.intro, 1), day1)], calendar: calendar)
        let plan = planner.plan(for: day1.adding(1, calendar: calendar), log: log)
        #expect(!plan.items.contains { $0.kind == .review })
    }

    @Test func onlyTheSelectedLanguageIsPlanned() {
        let go = [units(.intro, [10, 10], language: "go")]
        let rust = Planner(catalog: catalog(intro: [10], extra: go), settings: .default, calendar: calendar)
        #expect(rust.plan(for: day1, log: empty).items.allSatisfy { $0.track.language == "rust" })
        var settings = PlanSettings.default
        settings.language = "go"
        let goPlanner = Planner(catalog: catalog(intro: [10], extra: go), settings: settings, calendar: calendar)
        #expect(goPlanner.plan(for: day1, log: empty).items.map(\.unitID) == [id(.intro, 1, "go"), id(.intro, 2, "go")])
    }

    @Test func streakCountsCompletedDays() {
        let planner = Planner(catalog: catalog(intro: Array(repeating: 30, count: 10), interview: Array(repeating: 10, count: 20)),
                              settings: .default, calendar: calendar)
        var events: [StudyEvent] = []
        var log = StudyLog(events: events, calendar: calendar)
        for offset in 0..<3 {
            let day = day1.adding(offset, calendar: calendar)
            for item in planner.plan(for: day, log: log).items {
                events.append(StudyEvent(unitID: item.unitID, kind: item.kind, date: at(day)))
            }
            log = StudyLog(events: events, calendar: calendar)
        }
        let day4 = day1.adding(3, calendar: calendar)
        #expect(planner.streak(on: day1.adding(2, calendar: calendar), log: log) == 3)
        #expect(planner.streak(on: day4, log: log) == 3)
        #expect(planner.streak(on: day1.adding(4, calendar: calendar), log: log) == 0)
        #expect(planner.bestStreak(through: day4, log: log) == 3)
    }

    @Test func duplicateEventsFromTwoDevicesCollapse() {
        let unit = id(.intro, 1)
        let events = [learn(unit, day1), learn(unit, day1), learn(unit, day1.adding(2, calendar: calendar))]
        #expect(StudyLog(events: events, calendar: calendar).learnedDay[unit] == day1)
    }

    @Test func forecastWaitsForTheIntroduction() {
        let planner = Planner(catalog: catalog(intro: [60, 60], deepDive: [30, 30, 30, 30]), settings: .default, calendar: calendar)
        // 50 new minutes a day (60 minus 10 for reviews).
        let intro = planner.forecast(for: track(.intro), today: day1, log: empty)
        #expect(intro.remainingMinutes == 120)
        #expect(intro.finishDay == day1.adding(2, calendar: calendar))
        // The deep dive starts after 3 days of introduction and then takes 3 days.
        let deep = planner.forecast(for: track(.deepDive), today: day1, log: empty)
        #expect(deep.finishDay == day1.adding(5, calendar: calendar))
        #expect(planner.forecast(for: track(.cheatsheet), today: day1, log: empty).finishDay == nil)
    }

    @Test func budgetsFollowTheWeights() {
        let settings = PlanSettings(dailyMinutes: 60, introWeight: 1, deepDiveWeight: 1, interviewWeight: 2,
                                    introFirst: false, reviewMinutes: 0, reviewsEnabled: false)
        #expect(settings.budgets() == [.intro: 15, .deepDive: 15, .interview: 30])
        #expect(settings.budgets(active: [.interview]) == [.interview: 60])
        var zero = settings
        zero.introWeight = 0; zero.deepDiveWeight = 0; zero.interviewWeight = 0
        #expect(zero.budgets().values.reduce(0, +) == 60, "all-zero weights fall back to an even split")
    }

    @Test func settingsSavedWithoutNewKeysStillDecode() throws {
        let settings = try JSONDecoder().decode(PlanSettings.self, from: Data(#"{"dailyMinutes": 30}"#.utf8))
        #expect(settings.dailyMinutes == 30)
        #expect(settings.language == "rust")
        #expect(settings.introFirst)
    }

    @Test func unitIDsNameTheirTrack() {
        #expect(Track(unitID: "rust/deepDive/lecture-01") == track(.deepDive))
        #expect(Track(unitID: "rust/unknown/x") == nil)
    }

    @Test func dayArithmeticCrossesMonths() {
        let d = Day(year: 2026, month: 12, day: 31)
        #expect(d.adding(1, calendar: calendar) == Day(year: 2027, month: 1, day: 1))
        #expect(d.days(until: Day(year: 2027, month: 1, day: 10), calendar: calendar) == 10)
    }
}
