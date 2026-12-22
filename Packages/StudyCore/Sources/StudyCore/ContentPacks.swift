import CryptoKit
import Foundation

// Content updates without an app update (docs/content-spec/SPEC.md §12).
//
// `tools/content/academy_content.py pack` turns each `Content/<id>/` folder into a `.pack` file and
// lists them in `catalog.json`; the publish workflow signs the catalog and attaches everything to a
// GitHub Release. The app downloads the catalog, checks its signature, and installs packs whose
// version is newer than the one on the device. This file holds the parts that need no app state,
// so they can be tested.

/// A content version, `MAJOR.MINOR.PATCH`, as in `subject.json` `content.version`.
public struct ContentVersion: Comparable, Hashable, Sendable, CustomStringConvertible {
    public var major: Int
    public var minor: Int
    public var patch: Int

    public init(major: Int, minor: Int, patch: Int) {
        self.major = major
        self.minor = minor
        self.patch = patch
    }

    /// Parses `1.2.0`. Anything else is nil.
    public init?(_ text: String) {
        let parts = text.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3 else { return nil }
        let numbers = parts.compactMap { part -> Int? in
            guard !part.isEmpty, part.allSatisfy(\.isASCII), part.allSatisfy(\.isNumber) else { return nil }
            return Int(part)
        }
        guard numbers.count == 3 else { return nil }
        self.init(major: numbers[0], minor: numbers[1], patch: numbers[2])
    }

    public var description: String { "\(major).\(minor).\(patch)" }

    public static func < (lhs: ContentVersion, rhs: ContentVersion) -> Bool {
        (lhs.major, lhs.minor, lhs.patch) < (rhs.major, rhs.minor, rhs.patch)
    }

    /// How big the step from `self` to a newer version is; nil when `newer` isn't newer.
    public func update(to newer: ContentVersion) -> ContentUpdateKind? {
        guard self < newer else { return nil }
        if newer.major != major { return .major }
        if newer.minor != minor { return .minor }
        return .patch
    }
}

/// The size of a content update. MAJOR updates can remove or move lessons, so the app always asks
/// before installing one; the others keep every unit and card ID (the ID lock guarantees it).
public enum ContentUpdateKind: String, Sendable, Hashable {
    case patch, minor, major
}

public enum ContentPackError: LocalizedError, Equatable {
    case badSignature
    case unsupportedFormat(Int)
    case unsupportedSpec(Int)
    case hashMismatch
    case corrupt
    case mismatch(String)
    case missingFile(String)

    public var errorDescription: String? {
        switch self {
        case .badSignature: "The content catalog isn't signed by Coding Academy."
        case .unsupportedFormat: "This content needs a newer version of the app."
        case .unsupportedSpec: "This content needs a newer version of the app."
        case .hashMismatch: "The download was damaged. Try again."
        case .corrupt: "The download couldn't be read. Try again."
        case .mismatch(let detail): "The download doesn't match the catalog (\(detail))."
        case .missingFile(let name): "The download is missing \(name)."
        }
    }
}

/// `catalog.json`: every subject's newest published pack.
public struct ContentCatalog: Codable, Sendable, Hashable {
    /// The catalog and pack format this app reads (`PACK_FORMAT` in the content tool).
    public static let supportedFormat = 1
    /// The newest content spec this app understands (`specVersion` in `subject.json`). Optional
    /// files added later (such as `interview-keypoints.md`) don't raise it: older apps ignore them.
    public static let supportedSpecVersion = 1

    public var format: Int
    /// Grows with every publish (`YYYYMMDDHHMM`).
    public var catalogVersion: Int
    public var published: String?
    public var subjects: [Entry]

    public struct Entry: Codable, Sendable, Hashable, Identifiable {
        public var id: String
        public var name: String
        public var version: String
        public var specVersion: Int
        public var updated: String?
        /// "Rust 1.100 · 2024 edition".
        public var target: String?
        public var url: URL
        public var sha256: String
        public var bytes: Int
        /// The changelog lines of this version.
        public var changes: [String]

        public init(id: String, name: String, version: String, specVersion: Int = 1, updated: String? = nil,
                    target: String? = nil, url: URL, sha256: String, bytes: Int, changes: [String] = []) {
            self.id = id
            self.name = name
            self.version = version
            self.specVersion = specVersion
            self.updated = updated
            self.target = target
            self.url = url
            self.sha256 = sha256
            self.bytes = bytes
            self.changes = changes
        }

        public var contentVersion: ContentVersion? { ContentVersion(version) }

        /// Whether this app can read the pack.
        public var isSupported: Bool {
            specVersion <= ContentCatalog.supportedSpecVersion && contentVersion != nil
        }

        private enum CodingKeys: String, CodingKey {
            case id, name, version, specVersion, updated, target, url, sha256, bytes, changes
        }

        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            id = try container.decode(String.self, forKey: .id)
            name = try container.decode(String.self, forKey: .name)
            version = try container.decode(String.self, forKey: .version)
            specVersion = try container.decodeIfPresent(Int.self, forKey: .specVersion) ?? 1
            updated = try container.decodeIfPresent(String.self, forKey: .updated)
            target = try container.decodeIfPresent(String.self, forKey: .target)
            url = try container.decode(URL.self, forKey: .url)
            sha256 = try container.decode(String.self, forKey: .sha256)
            bytes = try container.decode(Int.self, forKey: .bytes)
            changes = try container.decodeIfPresent([String].self, forKey: .changes) ?? []
        }
    }

    public init(format: Int = ContentCatalog.supportedFormat, catalogVersion: Int, published: String? = nil,
                subjects: [Entry]) {
        self.format = format
        self.catalogVersion = catalogVersion
        self.published = published
        self.subjects = subjects
    }

    public func entry(_ id: String) -> Entry? { subjects.first { $0.id == id } }

    /// Checks the Ed25519 signature (`catalog.json.sig`, base64) against the app's public key
    /// (base64 of its 32 raw bytes), then decodes the catalog.
    public static func verified(_ data: Data, signature: String, publicKey: String) throws -> ContentCatalog {
        guard let keyData = Data(base64Encoded: publicKey.trimmingCharacters(in: .whitespacesAndNewlines)),
              let key = try? Curve25519.Signing.PublicKey(rawRepresentation: keyData),
              let signatureData = Data(base64Encoded: signature.trimmingCharacters(in: .whitespacesAndNewlines)),
              key.isValidSignature(signatureData, for: data) else {
            throw ContentPackError.badSignature
        }
        let catalog: ContentCatalog
        do {
            catalog = try JSONDecoder().decode(ContentCatalog.self, from: data)
        } catch {
            throw ContentPackError.corrupt
        }
        guard catalog.format <= supportedFormat else { throw ContentPackError.unsupportedFormat(catalog.format) }
        return catalog
    }
}

/// One subject's downloaded content: its manifest entry and every file of its package.
public struct ContentPack: Codable, Sendable {
    public var format: Int
    public var id: String
    public var version: String
    public var specVersion: Int
    /// The subject's `languages.json` entry, with paths such as `rust/intro`.
    public var entry: LanguageInfo
    /// File name (`intro.md`) → contents.
    public var files: [String: String]

    public init(format: Int = ContentCatalog.supportedFormat, id: String, version: String, specVersion: Int = 1,
                entry: LanguageInfo, files: [String: String]) {
        self.format = format
        self.id = id
        self.version = version
        self.specVersion = specVersion
        self.entry = entry
        self.files = files
    }

    /// Checks a downloaded pack against its catalog entry and unpacks it.
    public static func decode(_ data: Data, for expected: ContentCatalog.Entry) throws -> ContentPack {
        guard data.count == expected.bytes,
              SHA256.hash(data: data).map({ String(format: "%02x", $0) }).joined() == expected.sha256.lowercased() else {
            throw ContentPackError.hashMismatch
        }
        let pack: ContentPack
        do {
            let json = try (data as NSData).decompressed(using: .zlib) as Data
            pack = try JSONDecoder().decode(ContentPack.self, from: json)
        } catch {
            throw ContentPackError.corrupt
        }
        guard pack.format <= ContentCatalog.supportedFormat else { throw ContentPackError.unsupportedFormat(pack.format) }
        guard pack.specVersion <= ContentCatalog.supportedSpecVersion else {
            throw ContentPackError.unsupportedSpec(pack.specVersion)
        }
        guard pack.id == expected.id, pack.entry.id == expected.id else { throw ContentPackError.mismatch("subject") }
        guard pack.version == expected.version else { throw ContentPackError.mismatch("version") }
        for name in pack.requiredFiles where pack.files[name] == nil {
            throw ContentPackError.missingFile(name)
        }
        return pack
    }

    /// The files the manifest entry points to: `rust/intro` → `intro.md`.
    public var requiredFiles: [String] {
        var names: [String] = []
        for track in entry.tracks {
            names.append(track.file)
            names += [track.answers, track.exercises, track.cardExamples, track.keyPoints].compactMap { $0 }
        }
        let markdown = names + [entry.placement].compactMap { $0 }
        return markdown.map { Self.fileName($0, extension: "md") }
            + [entry.outcomes].compactMap { $0 }.map { Self.fileName($0, extension: "json") }
    }

    /// `rust/intro` → `intro.md`.
    public static func fileName(_ path: String, extension ext: String) -> String {
        (path.split(separator: "/").last.map(String.init) ?? path) + "." + ext
    }

    /// Compresses a pack the way the content tool does (raw DEFLATE of its JSON). For tests and tools.
    public func encoded() throws -> Data {
        let json = try JSONEncoder().encode(self)
        return try (json as NSData).compressed(using: .zlib) as Data
    }
}
