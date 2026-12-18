import Foundation
import StudyCore

/// The course planner's part of the app state. Courses live in `Preferences` (synced through
/// iCloud key-value storage); their daily plans and forecasts are worked out in `refresh()`.
extension StudyStore {
    var courses: [Course] { preferences.courses }

    var activeCourses: [Course] { courses.filter { !$0.isPaused } }

    func course(_ id: String) -> Course? { courses.first { $0.id == id } }

    var courseScheduler: CourseScheduler { CourseScheduler(catalog: catalog) }

    /// Subjects that have a placement quiz, in manifest order.
    var courseSubjects: [LanguageInfo] { languages.filter { placementBanks[$0.id] != nil } }

    /// Minutes a day of every active course.
    var courseMinutes: Int { activeCourses.reduce(0) { $0 + $1.dailyMinutes } }

    /// Recent quiz results from other courses, reused so the same areas aren't asked again.
    func reusableOutcomes(excluding courseID: String? = nil) -> [String: AreaOutcome] {
        CourseScheduler.recentOutcomes(courses.filter { $0.id != courseID }, today: today)
    }

    /// The quiz for a questionnaire. A retake avoids the questions asked last time and asks
    /// every area again.
    func makeQuiz(for request: CourseRequest, retaking course: Course? = nil, reuse: Bool = true) -> PlacementQuiz {
        let areas = request.areas(banks: placementBanks)
        let known = reuse && course == nil
            ? reusableOutcomes().filter { entry in areas.contains { $0.id == entry.key } }
            : [:]
        return PlacementQuiz(banks: request.subjects.compactMap { placementBanks[$0] }, areas: areas,
                             startLevels: request.startLevels(for: areas), known: known,
                             avoid: Set(course?.answers.map(\.questionID) ?? []),
                             seed: UInt64.random(in: 1...UInt64.max), day: today)
    }

    /// Builds the course from a finished quiz. A retake keeps the course's ID and start day.
    func buildCourse(_ request: CourseRequest, quiz: PlacementQuiz, title: String, replacing old: Course? = nil) -> Course {
        CourseBuilder.build(request: request, banks: placementBanks, outcomes: quiz.outcomes, answers: quiz.answers,
                            catalog: catalog, title: title, startDay: old?.startDay ?? today, id: old?.id ?? UUID().uuidString)
    }

    func saveCourse(_ course: Course) {
        if let index = preferences.courses.firstIndex(where: { $0.id == course.id }) {
            preferences.courses[index] = course
        } else {
            preferences.courses.append(course)
        }
    }

    func deleteCourse(_ id: String) {
        preferences.courses.removeAll { $0.id == id }
    }

    func setPaused(_ paused: Bool, course id: String) {
        guard let index = preferences.courses.firstIndex(where: { $0.id == id }) else { return }
        preferences.courses[index].isPaused = paused
    }

    /// Units this course shares with the other courses.
    func overlap(of course: Course) -> Set<String> {
        CourseScheduler.overlap(course, with: courses)
    }

    /// The area a unit belongs to, for grouping a path.
    func placementArea(_ id: String) -> PlacementArea? {
        guard let subject = id.split(separator: "/").first else { return nil }
        return placementBanks[String(subject)]?.area(id)
    }
}
