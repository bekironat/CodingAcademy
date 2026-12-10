import Foundation
import MarkdownCore
import Testing
@testable import StudyCore

/// Runs against every answers file the manifest lists, and the lecture file it belongs to.
@Suite struct AnswerTests {
    struct Case {
        var content: TrackContent
        var unmatched: [String]
    }

    let cases: [Case]

    init() throws {
        let manifest = try Fixtures.manifest.get()
        var cases: [Case] = []
        for language in manifest.languages {
            for file in language.tracks {
                guard let answers = file.answers else { continue }
                var content = try Fixtures.content(language.id, file.kind)
                let unmatched = content.attachAnswers(try Fixtures.load(answers + ".md"))
                cases.append(Case(content: content, unmatched: unmatched))
            }
        }
        self.cases = cases
    }

    /// Units that ask questions: every unit with a "Check your understanding" heading.
    private func questionUnits(_ content: TrackContent) -> [StudyUnit] {
        content.catalog.units.filter { unit in
            content.blocks(of: unit).contains {
                if case .heading(_, let inlines, _) = $0 { return AnswerKey.normalized(inlines.plainText) == "check your understanding" }
                return false
            }
        }
    }

    @Test func thereIsAtLeastOneAnswersFile() {
        #expect(!cases.isEmpty)
    }

    @Test func everyAnswerFindsItsQuestion() {
        for c in cases {
            #expect(c.unmatched.isEmpty, "Answers without a matching unit or question heading: \(c.unmatched)")
        }
    }

    @Test func everyQuestionSectionHasAnswers() {
        for c in cases {
            let units = questionUnits(c.content)
            #expect(!units.isEmpty)
            for unit in units {
                let titles = Set(c.content.answers.answers(for: unit).values.map { AnswerKey.normalized($0.title) })
                #expect(titles.contains("check your understanding"), "\(unit.id) has no answers to Check your understanding")
                #expect(titles.contains("discussion question"), "\(unit.id) has no answer to the Discussion question")
            }
        }
    }

    @Test func numberedAnswersMatchTheNumberOfQuestions() {
        for c in cases {
            for unit in questionUnits(c.content) {
                for (index, section) in c.content.answers.answers(for: unit) {
                    guard case .list(let questions) = c.content.document.blocks[index], questions.ordered,
                          case .list(let answers) = section.blocks.first, answers.ordered else { continue }
                    #expect(answers.items.count == questions.items.count,
                            "\(unit.id) › \(section.title): \(questions.items.count) questions, \(answers.items.count) answers")
                }
            }
        }
    }
}
