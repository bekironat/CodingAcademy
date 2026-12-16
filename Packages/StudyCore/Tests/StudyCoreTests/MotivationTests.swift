import Foundation
import Testing
@testable import StudyCore

private let calendar: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Europe/Istanbul")!
    return c
}()

private let start = Day(year: 2026, month: 11, day: 2)

private func at(_ day: Day) -> Date {
    calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: 20))!
}

/// One long track of 20-minute lessons, so each day's plan is three lessons (60 min).
private func makePlanner(minimum: Int = 10) -> Planner {
    let track = Track(language: "rust", kind: .intro)
    let units = (1...200).map { n in
        StudyUnit(id: "rust/intro/u\(n)", track: track, label: "\(n)", title: "Unit \(n)", groupID: "rust/intro/g",
                  minutes: 20, isReference: false, blocks: n..<(n + 1))
    }
    let catalog = Catalog(tracks: [TrackCatalog(track: track, groups: [UnitGroup(id: "rust/intro/g", label: "Part I", title: "",
                                                                                   unitIDs: units.map(\.id))], units: units)])
    return Planner(catalog: catalog, settings: PlanSettings(reviewsEnabled: false, streakMinimumMinutes: minimum), calendar: calendar)
}

/// Studies on the given day offsets: `lessons` lessons each day (from the plan, in order).
private func studyLog(_ planner: Planner, days: [Int], lessons: Int = 1, practice: [Int: Int] = [:]) -> StudyLog {
    var events: [StudyEvent] = []
    var recalls: [RecallEvent] = []
    var log = StudyLog(events: [], calendar: calendar)
    for offset in days.sorted() {
        let day = start.adding(offset, calendar: calendar)
        for item in planner.plan(for: day, log: log).items.prefix(lessons) {
            events.append(StudyEvent(unitID: item.unitID, kind: .learn, date: at(day)))
        }
        log = StudyLog(events: events, recalls: recalls, calendar: calendar)
    }
    for (offset, count) in practice {
        let day = start.adding(offset, calendar: calendar)
        for i in 0..<count {
            recalls.append(RecallEvent(itemID: "card-\(offset)-\(i)", unitID: "rust/intro/u1", source: .card, grade: .got, date: at(day)))
        }
    }
    return StudyLog(events: events, recalls: recalls, calendar: calendar)
}

@Suite struct StreakTests {
    @Test func aFewMinutesKeepTheStreakWithoutFinishingThePlan() {
        let planner = makePlanner()
        let log = studyLog(planner, days: [0, 1, 2], lessons: 1)
        let day3 = start.adding(2, calendar: calendar)
        #expect(!planner.plan(for: day3, log: log).isComplete)
        let status = planner.streakStatus(on: day3, log: log)
        #expect(status.current == 3)
        #expect(status.todayCounts)
    }

    @Test func belowTheMinimumDoesNotCount() {
        let planner = makePlanner(minimum: 30)
        let log = studyLog(planner, days: [0, 1], lessons: 1)
        #expect(planner.streak(on: start.adding(1, calendar: calendar), log: log) == 0)
    }

    @Test func todayIsPendingUntilItEnds() {
        let planner = makePlanner()
        let log = studyLog(planner, days: [0, 1])
        let status = planner.streakStatus(on: start.adding(2, calendar: calendar), log: log)
        #expect(status.current == 2)
        #expect(!status.todayCounts)
        #expect(status.isAtRisk)
    }

    @Test func sevenDaysEarnAFreezeThatCoversAMissedDay() {
        let planner = makePlanner()
        // Days 0–6 studied, day 7 missed, days 8–9 studied.
        let log = studyLog(planner, days: Array(0...6) + [8, 9])
        let day7 = planner.streakStatus(on: start.adding(6, calendar: calendar), log: log)
        #expect(day7.freezes == 1)
        let status = planner.streakStatus(on: start.adding(9, calendar: calendar), log: log)
        #expect(status.current == 9)
        #expect(status.freezes == 0)
        let timeline = planner.streakTimeline(through: start.adding(9, calendar: calendar), log: log)
        #expect(timeline.frozenDays == [start.adding(7, calendar: calendar)])
        let history = planner.history(from: start, through: start.adding(9, calendar: calendar), log: log)
        #expect(history.filter(\.frozen).map(\.day) == [start.adding(7, calendar: calendar)])
    }

    @Test func withoutAFreezeAMissedDayEndsTheStreak() {
        let planner = makePlanner()
        let log = studyLog(planner, days: [0, 1, 2, 4, 5])
        let status = planner.streakStatus(on: start.adding(5, calendar: calendar), log: log)
        #expect(status.current == 2)
        #expect(status.best == 3)
    }

    @Test func freezesAreCapped() {
        let planner = makePlanner()
        let log = studyLog(planner, days: Array(0..<30))
        let status = planner.streakStatus(on: start.adding(29, calendar: calendar), log: log)
        #expect(status.freezes == StreakRules.maxFreezes)
        #expect(status.daysToNextFreeze == 0)
    }

    @Test func practiceAloneKeepsTheStreak() {
        let planner = makePlanner()
        let log = studyLog(planner, days: [0], practice: [1: StreakRules.practiceItems])
        #expect(planner.streak(on: start.adding(1, calendar: calendar), log: log) == 2)
    }

    @Test func snapshotCarriesTheStreakState() {
        let planner = makePlanner()
        let log = studyLog(planner, days: [0, 1])
        let today = start.adding(2, calendar: calendar)
        let snapshot = planner.snapshot(today: today, days: 3, log: log, languageName: "Rust")
        let entry = try! #require(snapshot.entry(for: today))
        #expect(entry.streak == 2)
        #expect(entry.streakAtRisk)
        #expect(entry.streakMinimum == 10)
    }
}

@Suite struct AchievementTests {
    @Test func badgesFollowTheStats() {
        var stats = AchievementStats()
        stats.bestStreak = 8
        stats.unitsLearned = 1
        stats.finishedTracks = [.init(id: "rust/intro", title: "Rust from Zero")]
        let badges = Achievements.badges(for: stats)
        let earned = Set(badges.filter(\.isEarned).map(\.id))
        #expect(earned == ["streak-3", "streak-7", "units-1", "track-rust/intro"])
        #expect(Achievements.newlyEarned(badges, seen: ["streak-3", "units-1"]).map(\.id) == ["streak-7", "track-rust/intro"])
        #expect(badges.first { $0.id == "streak-30" }?.fraction == 8.0 / 30.0)
    }
}

@Suite struct OutcomeTests {
    @Test func everyLanguageHasOutcomesThatMatchItsParts() throws {
        let manifest = try Fixtures.manifest.get()
        for language in manifest.languages {
            let path = try #require(language.outcomes, "\(language.id) has no outcomes file")
            let outcomes = try SkillOutcomes.decode(Data(contentsOf: Fixtures.contentDirectory.appendingPathComponent(path + ".json")))
            #expect(!outcomes.summary.isEmpty)
            #expect(!outcomes.roles.isEmpty)
            let catalog = Catalog(tracks: try TrackKind.scheduled.map { try Fixtures.content(language.id, $0).catalog })
            let progress = outcomes.progress(language: language.id, catalog: catalog, log: StudyLog(events: []))
            #expect(progress.count == outcomes.skills.count, "\(language.id): a skill names a part that doesn't exist")
            // Every part of every scheduled track has a skill.
            let parts = catalog.tracks.flatMap(\.groups).filter { !$0.label.isEmpty }
            #expect(Set(progress.map(\.group.id)) == Set(parts.map(\.id)), "\(language.id): a part has no skill")
            #expect(progress.allSatisfy { !$0.isUnlocked && $0.total > 0 && !$0.skill.canDo.isEmpty })
        }
    }

    @Test func aSkillUnlocksWhenItsPartIsDone() {
        let planner = makePlanner()
        let outcomes = SkillOutcomes(summary: "", roles: [], skills: [
            .init(track: .intro, group: "Part I", headline: "All of it", canDo: ["x"], career: "y")])
        let all = planner.catalog.tracks[0].units.map { StudyEvent(unitID: $0.id, kind: .learn, date: at(start)) }
        let progress = outcomes.progress(language: "rust", catalog: planner.catalog, log: StudyLog(events: all, calendar: calendar))
        #expect(progress.first?.isUnlocked == true)
        #expect(progress.first?.unlockedOn == start)
    }
}
