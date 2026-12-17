import Foundation
import Testing
@testable import StudyCore

/// Runs against the bundled files in `Content/`, so content changes that break the structure fail here.
enum Fixtures {
    static let contentDirectory = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Content")

    static func load(_ path: String) throws -> String {
        try String(contentsOf: contentDirectory.appendingPathComponent(path), encoding: .utf8)
    }

    static let manifest = Result {
        try ContentManifest.decode(Data(contentsOf: contentDirectory.appendingPathComponent("languages.json")))
    }

    static func content(_ language: String, _ kind: TrackKind) throws -> TrackContent {
        let manifest = try manifest.get()
        let info = try #require(manifest.language(language))
        let file = try #require(info.file(for: kind))
        return CatalogBuilder.build(try load(file.file + ".md"), spec: .spec(for: Track(language: language, kind: kind)))
    }
}

/// Checks every language in the manifest, so a new language is tested as soon as it's added.
@Suite struct ManifestTests {
    let manifest = try! Fixtures.manifest.get()

    @Test func everyLanguageHasAllFourTracksAndTheirFilesExist() throws {
        #expect(!manifest.languages.isEmpty)
        #expect(Set(manifest.languages.map(\.id)).count == manifest.languages.count, "duplicate language IDs")
        for language in manifest.languages {
            #expect(Set(language.tracks.map(\.kind)) == Set(TrackKind.allCases), "\(language.id) is missing a track")
            #expect(!language.id.contains("/"), "language IDs are used in unit IDs and can't contain /")
            for file in language.tracks {
                #expect(throws: Never.self) { try Fixtures.load(file.file + ".md") }
                if let answers = file.answers {
                    #expect(throws: Never.self) { try Fixtures.load(answers + ".md") }
                }
            }
        }
    }

    @Test func everyTrackCutsIntoUniqueNonOverlappingUnits() throws {
        for language in manifest.languages {
            for track in language.trackList {
                let content = try Fixtures.content(language.id, track.kind)
                let units = content.catalog.units
                #expect(units.count >= 5, "\(track) has only \(units.count) units")
                #expect(Set(units.map(\.id)).count == units.count, "\(track) has duplicate unit IDs")
                #expect(units.allSatisfy { $0.id.hasPrefix(track.id + "/") })
                #expect(units.allSatisfy { Track(unitID: $0.id) == track })
                let sorted = units.sorted { $0.blocks.lowerBound < $1.blocks.lowerBound }
                for (a, b) in zip(sorted, sorted.dropFirst()) {
                    #expect(a.blocks.upperBound <= b.blocks.lowerBound, "\(a.id) overlaps \(b.id)")
                }
                #expect(!units.contains { $0.title == "Contents" })
                if track.kind == .cheatsheet {
                    #expect(content.catalog.studyUnits.isEmpty, "the cheat sheet is reference only")
                } else {
                    #expect(content.catalog.studyUnits.count >= 5)
                    #expect(units.last?.isReference == true, "References should come last in \(track)")
                }
            }
        }
    }
}

@Suite struct RustCatalogTests {
    @Test func introHasTwentyLessonsInFiveParts() throws {
        let content = try Fixtures.content("rust", .intro)
        let lessons = content.catalog.units.filter { $0.label.hasPrefix("Lesson") }
        #expect(lessons.count == 20)
        #expect(lessons.first?.id == "rust/intro/lesson-01")
        #expect(lessons.first?.title == "Hello, Cargo")
        #expect(lessons.last?.id == "rust/intro/lesson-20")
        let parts = content.catalog.groups.filter { $0.label.hasPrefix("Part") }
        #expect(parts.count == 5)
        #expect(parts.first?.label == "Part I")
        #expect(parts.first?.title == "Getting started")
        #expect(Set(content.catalog.units.filter(\.isReference).map(\.title)) == ["How to use this guide", "References"])
        #expect(content.unit(forAnchor: "lesson-05")?.id == "rust/intro/lesson-05")
    }

    @Test func deepDiveHasThirteenLecturesInFourPhases() throws {
        let content = try Fixtures.content("rust", .deepDive)
        let lectures = content.catalog.units.filter { $0.label.hasPrefix("Lecture") }
        #expect(lectures.count == 13)
        #expect(lectures.first?.id == "rust/deepDive/lecture-01")
        let phases = content.catalog.groups.filter { $0.label.hasPrefix("Phase") }
        #expect(phases.count == 4)
        #expect(phases.first?.title == "Ownership under the hood")
        // Lectures are dense: each should take a real study session.
        #expect(lectures.allSatisfy { (10...90).contains($0.minutes) }, "\(lectures.map(\.minutes))")
    }

    @Test func interviewSectionsAreNumbered() throws {
        let content = try Fixtures.content("rust", .interview)
        let sections = content.catalog.units.filter { $0.label.hasPrefix("§") }
        #expect(sections.count == 30)
        #expect(sections.first?.label == "§1")
        #expect(sections.first?.id == "rust/interview/ownership-and-moves")
        #expect(content.catalog.groups.filter { $0.label.hasPrefix("Part") }.count == 5)
    }

    @Test func cheatSheetIsAllReference() throws {
        let content = try Fixtures.content("rust", .cheatsheet)
        #expect(content.catalog.units.filter { $0.label.hasPrefix("§") }.count == 23)
        #expect(content.catalog.units.allSatisfy { $0.isReference })
    }
}

/// Unit counts and first IDs for the other subjects, so accidental restructuring shows up.
@Suite struct SubjectCatalogTests {
    @Test(arguments: ["csharp", "swift", "cs"])
    func introHasTwentyLessonsInFiveParts(_ id: String) throws {
        let content = try Fixtures.content(id, .intro)
        let lessons = content.catalog.units.filter { $0.label.hasPrefix("Lesson") }
        #expect(lessons.count == 20)
        #expect(lessons.first?.id == "\(id)/intro/lesson-01")
        #expect(lessons.last?.id == "\(id)/intro/lesson-20")
        #expect(content.catalog.groups.filter { $0.label.hasPrefix("Part") }.count == 5)
        #expect(Set(content.catalog.units.filter(\.isReference).map(\.title)) == ["How to use this guide", "References"])
    }

    @Test(arguments: ["csharp", "cs"])
    func deepDiveHasThirteenLecturesInFourPhases(_ id: String) throws {
        let content = try Fixtures.content(id, .deepDive)
        let lectures = content.catalog.units.filter { $0.label.hasPrefix("Lecture") }
        #expect(lectures.count == 13)
        #expect(lectures.first?.id == "\(id)/deepDive/lecture-01")
        #expect(content.catalog.groups.filter { $0.label.hasPrefix("Phase") }.count == 4)
        #expect(lectures.allSatisfy { (10...90).contains($0.minutes) }, "\(lectures.map(\.minutes))")
    }

    @Test(arguments: ["csharp", "swift", "cs"])
    func interviewHasThirtyNumberedSections(_ id: String) throws {
        let content = try Fixtures.content(id, .interview)
        let sections = content.catalog.units.filter { $0.label.hasPrefix("§") }
        #expect(sections.count == 30)
        #expect(sections.first?.label == "§1")
        #expect(content.catalog.groups.filter { $0.label.hasPrefix("Part") }.count == 5)
    }

    @Test func cheatSheetsAreAllReference() throws {
        #expect(try Fixtures.content("csharp", .cheatsheet).catalog.units.filter { $0.label.hasPrefix("§") }.count == 27)
        #expect(try Fixtures.content("swift", .cheatsheet).catalog.units.filter { $0.label.hasPrefix("§") }.count == 106)
        #expect(try Fixtures.content("cs", .cheatsheet).catalog.units.filter { $0.label.hasPrefix("§") }.count == 27)
    }

    @Test func firstInterviewSectionIDs() throws {
        #expect(try Fixtures.content("csharp", .interview).catalog.units.first { $0.label == "§1" }?.id
                == "csharp/interview/value-types-and-reference-types")
        #expect(try Fixtures.content("swift", .interview).catalog.units.first { $0.label == "§1" }?.id
                == "swift/interview/values-and-references")
        #expect(try Fixtures.content("cs", .interview).catalog.units.first { $0.label == "§1" }?.id
                == "cs/interview/big-o-and-complexity-analysis")
    }

    /// Swift's deep dive is the 68-week course ported from Swift Academy, labelled by week.
    @Test func swiftDeepDiveHasSixtyEightWeeksInElevenPhases() throws {
        let content = try Fixtures.content("swift", .deepDive)
        let weeks = content.catalog.units.filter { $0.label.hasPrefix("Week") }
        #expect(weeks.count == 68)
        #expect(weeks.first?.id == "swift/deepDive/week-01")
        #expect(weeks.last?.id == "swift/deepDive/week-68")
        let phases = content.catalog.groups.filter { $0.label.hasPrefix("Phase") }
        #expect(phases.count == 11)
        #expect(phases.first?.title == "Swift execution model")
        #expect(content.catalog.units.last?.title == "References")
        #expect(content.flashcards.count == 301)
        for week in weeks {
            #expect(content.flashcards(in: week).count >= 3, "\(week.id) has too few key definitions")
        }
    }

    @Test func swiftDeepDiveExercisesAndExamplesCoverEveryWeek() throws {
        let info = try #require(try Fixtures.manifest.get().language("swift"))
        let file = try #require(info.file(for: .deepDive))
        var content = try Fixtures.content("swift", .deepDive)
        let exerciseProblems = content.attachExercises(try Fixtures.load(try #require(file.exercises) + ".md"))
        #expect(exerciseProblems.isEmpty, "\(exerciseProblems)")
        let exampleProblems = content.attachCardExamples(try Fixtures.load(try #require(file.cardExamples) + ".md"))
        #expect(exampleProblems.isEmpty, "\(exampleProblems)")
        #expect(content.exercises.all.count == 136)
        for week in content.catalog.units where week.label.hasPrefix("Week") {
            #expect(content.exercises.exercises(in: week.id).count >= 2, "\(week.id) has too few exercises")
        }
        #expect(content.flashcards.allSatisfy { !$0.example.isEmpty })
    }
}

/// Subjects are grouped by the manifest's optional `category`.
@Suite struct CategoryTests {
    @Test func bundledSubjectsAreGrouped() throws {
        let manifest = try Fixtures.manifest.get()
        let groups = manifest.groups
        #expect(groups.map { $0.category } == [.language, .fundamentals])
        #expect(groups.first?.subjects.map { $0.id } == ["rust", "csharp", "swift"])
    }

    @Test func categoryDefaultsToLanguage() throws {
        let json = #"{"languages":[{"id":"go","name":"Go","systemImage":"hare","color":"cyan","tracks":[]}]}"#
        let manifest = try ContentManifest.decode(Data(json.utf8))
        #expect(manifest.languages.first?.category == .language)
        #expect(manifest.languages.first?.version == nil)
    }

    @Test func csFundamentalsHasItsOwnPickerGroup() throws {
        let manifest = try Fixtures.manifest.get()
        #expect(manifest.language("cs")?.category == .fundamentals)
        #expect(manifest.groups.map(\.category) == [.language, .fundamentals])
        #expect(manifest.groups.last?.category.title == "Computer Science")
    }

    @Test func categoryRoundTrips() throws {
        let info = LanguageInfo(id: "godot", name: "Godot", systemImage: "gamecontroller", color: "blue",
                                version: nil, category: .engine, tracks: [])
        let decoded = try JSONDecoder().decode(LanguageInfo.self, from: JSONEncoder().encode(info))
        #expect(decoded == info)
    }
}
