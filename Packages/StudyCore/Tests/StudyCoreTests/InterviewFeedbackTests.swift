import Foundation
import Testing
@testable import StudyCore

@Suite struct InterviewFeedbackTests {
    static let ownership = [
        KeyPoint(weight: .must, text: "Every value has exactly one owner", phrases: ["one owner", "single owner"]),
        KeyPoint(weight: .must, text: "The value is dropped when its owner goes out of scope",
                 phrases: ["out of scope", "dropped"]),
        KeyPoint(weight: .must, text: "Memory is managed without a garbage collector",
                 phrases: ["garbage collector", "no gc"]),
        KeyPoint(weight: .bonus, text: "Applies to any resource through Drop (RAII)", phrases: ["raii"]),
    ]

    let grader = AnswerGrader()

    @Test func aFullAnswerGetsGotIt() {
        let answer = """
        Each value has a single owner. When the owner goes out of scope the value is dropped, \
        so Rust frees memory without a garbage collector. It's basically RAII.
        """
        let feedback = grader.grade(answer, points: Self.ownership)
        #expect(feedback.suggested == .got)
        #expect(feedback.points.allSatisfy { $0.coverage == .covered })
        #expect(feedback.reason == "You covered 3 of 3 key points, plus 1 extra.")
    }

    @Test func missingPointsLowerTheGradeAndAreListed() {
        let answer = "Every value has one owner and it gets dropped at the end of its scope."
        let feedback = grader.grade(answer, points: Self.ownership)
        #expect(feedback.suggested == .partly)
        #expect(feedback.missed.map(\.text).contains("Memory is managed without a garbage collector"))

        let weak = grader.grade("It is about memory and pointers in general.", points: Self.ownership)
        #expect(weak.suggested == .missed)
        #expect(grader.grade("  ", points: Self.ownership).suggested == .missed)
    }

    @Test func toleratesWordFormsTyposAndSpeech() {
        // Stems: "dropping" ~ "dropped", "owners" ~ "owner"; typo: "colector"; spoken: "ampersand mutable".
        #expect(AnswerGrader.tokens("dropping owners") == AnswerGrader.tokens("dropped owner"))
        let feedback = grader.grade("Values have one owner, dropping happens out of scope, no garbage colector.",
                                    points: Self.ownership)
        #expect(feedback.suggested == .got)
        #expect(AnswerGrader.tokens("ampersand mutable T") == AnswerGrader.tokens("&mut T"))
        #expect(AnswerGrader.tokens("Box<dyn Trait>") == ["box", "dyn", "trait"])
    }

    @Test func phraseWordsMayHaveAFewWordsBetweenThem() {
        #expect(AnswerGrader.contains(AnswerGrader.tokens("only one single owner"), phrase: AnswerGrader.tokens("one owner")))
        #expect(AnswerGrader.contains(AnswerGrader.tokens("one value per owner"), phrase: AnswerGrader.tokens("one owner")))
        #expect(!AnswerGrader.contains(AnswerGrader.tokens("owner of one"), phrase: AnswerGrader.tokens("one owner")))
    }

    @Test func meaningSimilarityCanCoverAPoint() {
        let similar = AnswerGrader { sentence, point in
            sentence.contains("automatic") && point.contains("garbage") ? 0.9 : 0.1
        }
        let feedback = similar.grade("One owner, dropped out of scope, and cleanup is automatic and deterministic.",
                                     points: Self.ownership)
        #expect(feedback.points[2].coverage == .covered)
        #expect(feedback.suggested == .got)
    }

    @Test func parsesTheKeyPointsFormat() {
        let source = """
        # Demo — Key points

        ## 1. Ownership

        ### What is `ownership`?

        - must: One owner | one owner; single owner
        - bonus: RAII
        - note: ignored line
        """
        let entries = KeyPointSet.entries(source)
        #expect(entries.count == 1)
        #expect(entries[0].section == "1. Ownership")
        #expect(entries[0].points == [
            KeyPoint(weight: .must, text: "One owner", phrases: ["one owner", "single owner"]),
            KeyPoint(weight: .bonus, text: "RAII", phrases: []),
        ])
        #expect(KeyPointSet.stripLabel("12. Important standard traits") == "Important standard traits")
    }

    @Test func speechStats() {
        let stats = SpeechStats(transcript: "Um, so ownership means, uh, one owner", seconds: 6)
        #expect(stats.words == 7)
        #expect(stats.fillers == 2)
        #expect(stats.wordsPerMinute == 70)
    }

    /// Every subject that has key points: every entry matches exactly one question.
    @Test func everyKeyPointsFileMatchesItsQuestions() throws {
        let manifest = try Fixtures.manifest.get()
        var checked = 0
        for language in manifest.languages {
            guard let file = language.file(for: .interview), let path = file.keyPoints else { continue }
            let content = try Fixtures.content(language.id, .interview)
            let built = KeyPointSet.build(try Fixtures.load(path + ".md"), questions: content.interviewQuestions,
                                          units: content.catalog.units)
            #expect(built.unmatched.isEmpty, "\(language.id): \(built.unmatched)")
            #expect(built.points.values.allSatisfy { points in points.contains { $0.weight == .must } })
            if language.id == "rust" {
                #expect(built.points.count == content.interviewQuestions.count, "every Rust question has key points")
                // The model answer itself should earn Got It: a sanity check on the phrases.
                var weak: [String] = []
                for question in content.interviewQuestions {
                    guard let points = built.points[question.id] else { continue }
                    let answer = question.answer.map(\.plainText).joined(separator: "\n")
                    if grader.grade(answer, points: points).suggested == .missed { weak.append(question.promptText) }
                }
                #expect(weak.count <= 5, "model answers graded Missed: \(weak)")
            }
            checked += 1
        }
        #expect(checked >= 1)
    }
}
