import CryptoKit
import Foundation
import Testing
@testable import StudyCore

/// Content updates: versions, the signed catalog and the packs, including files made by the
/// Python content tool (`academy_content.py pack` and `sign`), so the two sides stay compatible.
struct ContentPackTests {
    // Made with academy_content.py's pack format and a throwaway test key (not the real one).
    static let testPublicKey = "6RF7LjiHxWMxLCPZ+NwZPYjoiFd4FOuFtd4yU9vQBzo="
    static let pythonCatalog = "ewogICJmb3JtYXQiOiAxLAogICJjYXRhbG9nVmVyc2lvbiI6IDIwMjYxMjIxMTkwMCwKICAicHVibGlzaGVkIjogIjIwMjYtMTItMjFUMTk6MDA6MDBaIiwKICAic3ViamVjdHMiOiBbCiAgICB7CiAgICAgICJpZCI6ICJkZW1vIiwKICAgICAgIm5hbWUiOiAiRGVtbyIsCiAgICAgICJ2ZXJzaW9uIjogIjEuMy4wIiwKICAgICAgInNwZWNWZXJzaW9uIjogMSwKICAgICAgInVwZGF0ZWQiOiAiMjAyNi0xMi0yMSIsCiAgICAgICJ0YXJnZXQiOiAiRGVtbyAxIiwKICAgICAgInVybCI6ICJodHRwczovL2V4YW1wbGUuY29tL2RlbW8tMS4zLjAucGFjayIsCiAgICAgICJzaGEyNTYiOiAiZGJkODU3NzRlZjAwNWI1YTFiZmNjZmMzNjgwNDNiZWM2ZjBkZDIzYjI1MDU1NWQ1ZjcyNjE1ZjMzYjE3NzEwZCIsCiAgICAgICJieXRlcyI6IDIxMCwKICAgICAgImNoYW5nZXMiOiBbCiAgICAgICAgIkZpeGVkIGEgdHlwby4iCiAgICAgIF0KICAgIH0KICBdCn0K"
    static let pythonSignature = "QCBK4dhUD4iEKdTqk0sQxj+0ycE3BrEbx7g9BED5YEzhg1Ay5TiFobuMo655nvHjv1VwUqvePucs+OszE9SOCg=="
    static let pythonPack = "VY8xzsIwDIWvUpm1KlRsnRngAgz8ZQjBVIEk/pW4SKjqKVi5AOfgJpyEuFAJNr9nve/ZHaDncIGqA60YG5IZrPJNqxqEHDRZCsna2VZkQ8pGqP62OZh9svfoKNleOUxq8VbxEhndygmhgsgqJJOD0ieJdnAwFj/ZqUn1kjkZL7xRsmE7ErNDIJdtMC361HvGEA35cVlCnw/EKE8M+cIJapL9hmtf++Xjbi1lz9u19nJouzui5uIYB17XDywKTjFU5e+L8R/1eqwuv88oi3kxg/4F"

    @Test func versionsCompareAndClassify() {
        let v120 = ContentVersion("1.2.0")!
        #expect(ContentVersion("1.10.0")! > ContentVersion("1.9.3")!)
        #expect(v120.update(to: ContentVersion("1.2.1")!) == .patch)
        #expect(v120.update(to: ContentVersion("1.3.0")!) == .minor)
        #expect(v120.update(to: ContentVersion("2.0.0")!) == .major)
        #expect(v120.update(to: v120) == nil)
        #expect(ContentVersion("1.2") == nil)
        #expect(ContentVersion("1.2.x") == nil)
        #expect(ContentVersion("1.-2.0") == nil)
        #expect(v120.description == "1.2.0")
    }

    @Test func readsWhatThePythonToolWrites() throws {
        let catalogData = Data(base64Encoded: Self.pythonCatalog)!
        let catalog = try ContentCatalog.verified(catalogData, signature: Self.pythonSignature,
                                                  publicKey: Self.testPublicKey)
        #expect(catalog.catalogVersion == 202612211900)
        let entry = try #require(catalog.entry("demo"))
        #expect(entry.contentVersion == ContentVersion("1.3.0"))
        #expect(entry.changes == ["Fixed a typo."])
        #expect(entry.isSupported)

        let pack = try ContentPack.decode(Data(base64Encoded: Self.pythonPack)!, for: entry)
        #expect(pack.entry.name == "Demo")
        #expect(pack.entry.tracks.first?.file == "demo/intro")
        #expect(pack.files["intro.md"] == "# Demo from Zero\n\nHéllo ✓\n")
        #expect(pack.requiredFiles == ["intro.md"])
    }

    @Test func rejectsATamperedCatalog() {
        var data = Data(base64Encoded: Self.pythonCatalog)!
        data[data.count - 3] ^= 1
        #expect(throws: ContentPackError.badSignature) {
            try ContentCatalog.verified(data, signature: Self.pythonSignature, publicKey: Self.testPublicKey)
        }
        let otherKey = Curve25519.Signing.PrivateKey().publicKey.rawRepresentation.base64EncodedString()
        #expect(throws: ContentPackError.badSignature) {
            try ContentCatalog.verified(Data(base64Encoded: Self.pythonCatalog)!, signature: Self.pythonSignature,
                                        publicKey: otherKey)
        }
    }

    @Test func rejectsADamagedOrMismatchedPack() throws {
        let catalog = try ContentCatalog.verified(Data(base64Encoded: Self.pythonCatalog)!,
                                                  signature: Self.pythonSignature, publicKey: Self.testPublicKey)
        let entry = try #require(catalog.entry("demo"))
        var data = Data(base64Encoded: Self.pythonPack)!
        data[10] ^= 1
        #expect(throws: ContentPackError.hashMismatch) { try ContentPack.decode(data, for: entry) }

        var renamed = entry
        renamed.id = "other"
        #expect(throws: ContentPackError.mismatch("subject")) {
            try ContentPack.decode(Data(base64Encoded: Self.pythonPack)!, for: renamed)
        }
    }

    @Test func roundTripsAndRequiresTrackFiles() throws {
        let entry = LanguageInfo(id: "demo", name: "Demo", systemImage: "star", color: "blue", version: nil,
                                 tracks: [.init(kind: .deepDive, file: "demo/deep-dive", title: "Deep",
                                                answers: "demo/deep-dive-answers")],
                                 outcomes: "demo/outcomes", placement: "demo/placement")
        let pack = ContentPack(id: "demo", version: "2.0.0", entry: entry,
                               files: ["deep-dive.md": "# Deep", "outcomes.json": "{}", "placement.md": "# P"])
        #expect(pack.requiredFiles.sorted() == ["deep-dive-answers.md", "deep-dive.md", "outcomes.json", "placement.md"])
        let data = try pack.encoded()
        let catalogEntry = ContentCatalog.Entry(
            id: "demo", name: "Demo", version: "2.0.0", url: URL(string: "https://example.com/demo.pack")!,
            sha256: SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined(), bytes: data.count)
        #expect(throws: ContentPackError.missingFile("deep-dive-answers.md")) {
            try ContentPack.decode(data, for: catalogEntry)
        }
    }

    @Test func refusesNewerSpecs() {
        var entry = ContentCatalog.Entry(id: "demo", name: "Demo", version: "1.0.0", url: URL(string: "https://example.com")!,
                                         sha256: "", bytes: 0)
        #expect(entry.isSupported)
        entry.specVersion = ContentCatalog.supportedSpecVersion + 1
        #expect(!entry.isSupported)
    }
}
