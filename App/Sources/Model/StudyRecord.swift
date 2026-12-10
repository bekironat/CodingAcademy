import Foundation
import StudyCore
import SwiftData

/// One "I studied this" or "I reviewed this" tap. Synced with iCloud (CloudKit private database),
/// so every property has a default and nothing is unique: two devices may record the same unit,
/// and `StudyLog` collapses those duplicates.
@Model
final class StudyRecord {
    var unitID: String = ""
    var kindRaw: String = StudyKind.learn.rawValue
    var date: Date = Date.now

    init(unitID: String, kind: StudyKind, date: Date = .now) {
        self.unitID = unitID
        self.kindRaw = kind.rawValue
        self.date = date
    }

    var kind: StudyKind { StudyKind(rawValue: kindRaw) ?? .learn }

    var event: StudyEvent { StudyEvent(unitID: unitID, kind: kind, date: date) }
}

/// One recall grade: "Got it / Partly / Missed" after the answers, a review, a flashcard or a
/// mock-interview question, or an exercise result. Synced like `StudyRecord`.
@Model
final class RecallRecord {
    var itemID: String = ""
    var unitID: String = ""
    var sourceRaw: String = RecallSource.answers.rawValue
    var gradeRaw: String = RecallGrade.got.rawValue
    var date: Date = Date.now

    init(_ event: RecallEvent) {
        itemID = event.itemID
        unitID = event.unitID
        sourceRaw = event.source.rawValue
        gradeRaw = event.grade.rawValue
        date = event.date
    }

    var event: RecallEvent {
        RecallEvent(itemID: itemID, unitID: unitID, source: RecallSource(rawValue: sourceRaw) ?? .answers,
                    grade: RecallGrade(rawValue: gradeRaw) ?? .got, date: date)
    }
}

enum Persistence {
    /// Uses the CloudKit container from the entitlements when the app is signed with one;
    /// unsigned local builds fall back to a store on this device.
    static func makeContainer() -> ModelContainer {
        let schema = Schema([StudyRecord.self, RecallRecord.self])
        do {
            return try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, cloudKitDatabase: .automatic))
        } catch {
            do {
                return try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, cloudKitDatabase: .none))
            } catch {
                // Last resort: keep the app usable for this session.
                return try! ModelContainer(for: schema, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
            }
        }
    }

    /// Whether this device is signed in to iCloud. Sync also needs a signed build with the iCloud capability.
    static var iCloudAvailable: Bool { FileManager.default.ubiquityIdentityToken != nil }
}
