import Testing
@testable import StudyCore

@Suite struct DocCLinksTests {
    let sample = """
    As introduced in <doc:Functions>, see <doc:Closures#Capturing-Values>.
    Again: <doc:Functions>.

    ```swift
    let link = "<doc:Functions>"   // code stays as written
    ```

    Inline `<doc:Functions>` code too.
    """

    @Test func findsEachReferenceOnceOutsideCode() {
        #expect(DocCLinks.references(in: sample) == ["Functions", "Closures#Capturing-Values"])
    }

    @Test func rewritesWithKnownTitlesAndFallbacks() {
        let out = DocCLinks.rewrite(sample, titles: ["Functions": "Functions [Guide]"])
        #expect(out.contains("As introduced in [Functions \\[Guide\\]](doc:Functions), see [Capturing Values](doc:Closures#Capturing-Values)."))
        #expect(out.contains("let link = \"<doc:Functions>\""))
        #expect(out.contains("Inline `<doc:Functions>` code too."))
    }

    @Test func fallbackTitlesAreReadable() {
        #expect(DocCLinks.fallbackTitle(for: "TheBasics") == "The Basics")
        #expect(DocCLinks.fallbackTitle(for: "ClassesAndStructures") == "Classes and Structures")
        #expect(DocCLinks.fallbackTitle(for: "AutomaticReferenceCounting#Strong-Reference-Cycles-for-Closures")
                == "Strong Reference Cycles for Closures")
    }
}
