import Foundation
import MarkdownCore
import Testing
@testable import StudyCore

/// Term links, the concept graph, search and card faces, checked for every language in the
/// manifest so a new language is covered as soon as it's added.
@Suite struct LearningAidsTests {
    static let languages = (try? Fixtures.manifest.get().languages.map(\.id)) ?? []

    func deepDive(_ language: String) throws -> TrackContent {
        var content = try Fixtures.content(language, .deepDive)
        let file = try #require(try Fixtures.manifest.get().language(language)?.file(for: .deepDive))
        if let examples = file.cardExamples { content.attachCardExamples(try Fixtures.load(examples + ".md")) }
        if let exercises = file.exercises { content.attachExercises(try Fixtures.load(exercises + ".md")) }
        return content
    }

    func glossary(_ content: TrackContent) -> Glossary {
        Glossary(cards: content.flashcards, catalog: content.catalog)
    }

    func lecture(_ content: TrackContent, _ number: Int) -> StudyUnit {
        content.catalog.studyUnits.first { ConceptGraph.week(of: $0) == number }!
    }

    func links(in blocks: [MarkdownBlock]) -> [(destination: String, text: String)] {
        var found: [(String, String)] = []
        func walk(_ inlines: [MarkdownInline]) {
            for inline in inlines {
                switch inline {
                case .link(let d, _, let c): found.append((d, c.plainText))
                case .emphasis(let c), .strong(let c): walk(c)
                default: break
                }
            }
        }
        func walk(_ block: MarkdownBlock) {
            switch block {
            case .paragraph(let i): walk(i)
            case .list(let l): l.items.forEach { $0.blocks.forEach(walk) }
            case .blockQuote(let b, _): b.forEach(walk)
            case .table(let t): t.rows.forEach { $0.forEach(walk) }
            default: break
            }
        }
        blocks.forEach(walk)
        return found
    }

    @Test(arguments: languages)
    func termsLinkOncePerUnitToTheirCards(language: String) throws {
        let content = try deepDive(language)
        let glossary = glossary(content)
        let last = try #require(content.catalog.studyUnits.last)
        let (blocks, used) = glossary.link(content.blocks(of: last), in: last)
        let found = links(in: blocks).filter { $0.destination.hasPrefix(Glossary.linkPrefix) }
        #expect(!found.isEmpty, "\(last.id) links no terms")
        #expect(Set(used).count == used.count, "a term is linked once per unit")
        #expect(found.count == used.count)
        // Every link points at a real card of the same language.
        for link in found {
            let card = glossary.card(forDestination: link.destination)
            #expect(card != nil, "\(link.destination)")
            #expect(card?.unitID.hasPrefix(language + "/") == true)
        }
    }

    @Test(arguments: languages)
    func ownKeyDefinitionsStayPlain(language: String) throws {
        let content = try deepDive(language)
        let glossary = glossary(content)
        let first = lecture(content, 1)
        let (blocks, _) = glossary.link(content.blocks(of: first), in: first)
        var inKeyDefinitions = false
        for block in blocks {
            if case .heading(let level, let inlines, _) = block {
                if inlines.plainText == "Key definitions" { inKeyDefinitions = true; continue }
                if inKeyDefinitions, level <= 4 { inKeyDefinitions = false }
            }
            if inKeyDefinitions { #expect(links(in: [block]).isEmpty) }
        }
    }

    @Test(arguments: languages)
    func linksAcrossTheWholeLanguage(language: String) throws {
        let content = try deepDive(language)
        let glossary = glossary(content)
        let total = content.catalog.units.reduce(0) { $0 + glossary.link(content.blocks(of: $1), in: $1).cardIDs.count }
        #expect(total > 30, "found \(total)")
        // The other tracks link to the deep dive's terms too.
        var others = 0
        for kind in [TrackKind.intro, .interview] {
            let other = try Fixtures.content(language, kind)
            others += other.catalog.units.reduce(0) { $0 + glossary.link(other.blocks(of: $1), in: $1).cardIDs.count }
        }
        #expect(others > 10, "found \(others)")
    }

    @Test(arguments: languages)
    func conceptGraphFindsEarlierLectures(language: String) throws {
        let content = try deepDive(language)
        let glossary = glossary(content)
        var used: [String: [String]] = [:]
        for unit in content.catalog.units { used[unit.id] = glossary.link(content.blocks(of: unit), in: unit).cardIDs }
        let graph = ConceptGraph(content: content, usedTerms: used)
        let order = Dictionary(uniqueKeysWithValues: content.catalog.units.enumerated().map { ($1.id, $0) })
        for (unit, links) in graph.prerequisites {
            #expect(links.count <= 6)
            // Prerequisites are always earlier lectures.
            for link in links { #expect(order[link.unitID]! < order[unit]!) }
        }
        #expect(graph.prerequisites[lecture(content, 1).id]?.isEmpty != false, "the first lecture builds on nothing")
        #expect(!graph.dependents.isEmpty)
        let lecturesWithPrerequisites = graph.prerequisites.values.filter { !$0.isEmpty }.count
        #expect(lecturesWithPrerequisites >= 3, "found \(lecturesWithPrerequisites)")
    }

    @Test func lectureAndWeekMentionsIncludeRanges() {
        #expect(ConceptGraph.mentionedWeeks(in: "as in Week 01 and Weeks 30–34") == [1, 30, 31, 32, 33, 34])
        #expect(ConceptGraph.mentionedWeeks(in: "Weeks 41 and 43") == [41, 43])
        #expect(ConceptGraph.mentionedWeeks(in: "see Lecture 03 and Lectures 07–09") == [3, 7, 8, 9])
    }

    @Test(arguments: languages)
    func searchFindsDefinitionsSectionsAndQuestions(language: String) throws {
        let content = try deepDive(language)
        let interview = try Fixtures.content(language, .interview)
        let index = SearchIndex(contents: [content, interview])
        let card = try #require(content.flashcards.first)
        let results = index.search(card.termText)
        #expect(results.contains { $0.kind == .definition && $0.itemID == card.id }, "\(card.termText)")
        let question = try #require(interview.interviewQuestions.first)
        let words = question.promptText.split(separator: " ").prefix(4).joined(separator: " ")
        #expect(index.search(words).contains { $0.kind == .question }, "\(words)")
        #expect(index.search("x").isEmpty)
        #expect(index.search("zzqqxx nothing").isEmpty)
    }

    @Test(arguments: languages)
    func cardFaces(language: String) throws {
        let cards = try deepDive(language).flashcards
        let withCloze = cards.filter { $0.cloze != nil }
        #expect(withCloze.count > cards.count / 4, "found \(withCloze.count) of \(cards.count)")
        for card in withCloze {
            let cloze = try #require(card.cloze)
            #expect(!cloze.answer.isEmpty)
            #expect(cloze.blocks.map(\.plainText).joined().contains("______"))
        }
        let day = Day(year: 2026, month: 12, day: 10)
        let card = try #require(withCloze.first)
        #expect(card.mixedFace(on: day) == card.mixedFace(on: day))
        #expect(Set(cards.map { $0.mixedFace(on: day) }) == Set(CardFace.allCases))
    }

    @Test func definitionHidesTheTerm() {
        let card = Flashcard(id: "rust/deepDive/lecture-01#card-niche", unitID: "rust/deepDive/lecture-01",
                             term: [.text("Niche")],
                             definition: [.paragraph([.text("A niche is a bit pattern a type never uses.")])],
                             example: [])
        #expect(!card.definitionHidingTerm.map(\.plainText).joined().lowercased().contains("niche"))
    }

    @Test func mastery() {
        let unit = "rust/deepDive/lecture-01"
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        let learn = StudyEvent(unitID: unit, kind: .learn, date: date)
        #expect(StudyLog(events: []).mastery(of: unit) == .notStudied)
        #expect(StudyLog(events: [learn]).mastery(of: unit) == .learned)
        let partly = RecallEvent(itemID: unit, unitID: unit, source: .answers, grade: .partly, date: date)
        #expect(StudyLog(events: [learn], recalls: [partly]).mastery(of: unit) == .needsWork)
        let reviews = [learn,
                       StudyEvent(unitID: unit, kind: .review, date: date.addingTimeInterval(86_400)),
                       StudyEvent(unitID: unit, kind: .review, date: date.addingTimeInterval(5 * 86_400))]
        #expect(StudyLog(events: reviews).mastery(of: unit) == .solid)
    }
}
