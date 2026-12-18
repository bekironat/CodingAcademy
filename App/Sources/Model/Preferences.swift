import Foundation
import Observation
import StudyCore
import SwiftUI

/// The study plan settings sync through iCloud key-value storage so every device plans the same day.
/// Reminder time and reading options stay on each device.
@MainActor
@Observable
final class Preferences {
    private static let planKey = "planSettings"
    private static let coursesKey = "courses"
    private let defaults = UserDefaults.standard
    private let cloud = NSUbiquitousKeyValueStore.default

    var plan: PlanSettings {
        didSet {
            guard plan != oldValue, let data = try? JSONEncoder().encode(plan) else { return }
            defaults.set(data, forKey: Self.planKey)
            cloud.set(data, forKey: Self.planKey)
        }
    }

    /// Courses from the course planner. Synced like the plan, so every device shows the same paths.
    var courses: [Course] {
        didSet {
            guard courses != oldValue, let data = try? JSONEncoder().encode(courses) else { return }
            defaults.set(data, forKey: Self.coursesKey)
            cloud.set(data, forKey: Self.coursesKey)
        }
    }

    var remindersEnabled: Bool { didSet { defaults.set(remindersEnabled, forKey: "remindersEnabled") } }
    /// Minutes after midnight.
    var reminderMinute: Int { didSet { defaults.set(reminderMinute, forKey: "reminderMinute") } }

    /// An evening nudge on days the streak isn't kept yet.
    var streakReminderEnabled: Bool { didSet { defaults.set(streakReminderEnabled, forKey: "streakReminderEnabled") } }
    /// Minutes after midnight.
    var streakReminderMinute: Int { didSet { defaults.set(streakReminderMinute, forKey: "streakReminderMinute") } }

    var textSizeIndex: Int { didSet { defaults.set(textSizeIndex, forKey: "textSizeIndex") } }
    var wrapCode: Bool { didSet { defaults.set(wrapCode, forKey: "wrapCode") } }
    var showLineNumbers: Bool { didSet { defaults.set(showLineNumbers, forKey: "showLineNumbers") } }

    /// Which side flashcards show first: "mixed", or a `CardFace` raw value.
    var cardStyle: String { didSet { defaults.set(cardStyle, forKey: "cardStyle") } }

    /// Listen mode: the voice (nil picks the best installed English voice), the speaking rate as
    /// a multiple of the normal rate, and whether code is described aloud by the on-device model.
    var voiceIdentifier: String? { didSet { defaults.set(voiceIdentifier, forKey: "voiceIdentifier") } }
    var speechRate: Double { didSet { defaults.set(speechRate, forKey: "speechRate") } }
    var describeCodeAloud: Bool { didSet { defaults.set(describeCodeAloud, forKey: "describeCodeAloud") } }

    static let textSizes: [DynamicTypeSize] = [.xSmall, .small, .medium, .large, .xLarge, .xxLarge, .xxxLarge, .accessibility1, .accessibility2]

    init() {
        let local = defaults.data(forKey: Self.planKey)
        let synced = NSUbiquitousKeyValueStore.default.data(forKey: Self.planKey)
        plan = (synced ?? local).flatMap { try? JSONDecoder().decode(PlanSettings.self, from: $0) } ?? .default
        let coursesData = NSUbiquitousKeyValueStore.default.data(forKey: Self.coursesKey) ?? defaults.data(forKey: Self.coursesKey)
        courses = coursesData.flatMap { try? JSONDecoder().decode([Course].self, from: $0) } ?? []
        remindersEnabled = defaults.bool(forKey: "remindersEnabled")
        reminderMinute = defaults.object(forKey: "reminderMinute") as? Int ?? 19 * 60
        streakReminderEnabled = defaults.object(forKey: "streakReminderEnabled") as? Bool ?? true
        streakReminderMinute = defaults.object(forKey: "streakReminderMinute") as? Int ?? 21 * 60
        textSizeIndex = defaults.object(forKey: "textSizeIndex") as? Int ?? 3
        wrapCode = defaults.bool(forKey: "wrapCode")
        showLineNumbers = defaults.bool(forKey: "showLineNumbers")
        cardStyle = defaults.string(forKey: "cardStyle") ?? "mixed"
        voiceIdentifier = defaults.string(forKey: "voiceIdentifier")
        speechRate = defaults.object(forKey: "speechRate") as? Double ?? 1.0
        describeCodeAloud = defaults.object(forKey: "describeCodeAloud") as? Bool ?? true
        cloud.synchronize()
    }

    /// Picks up plan changes made on another device.
    func observeCloudChanges() async {
        for await _ in NotificationCenter.default.notifications(named: NSUbiquitousKeyValueStore.didChangeExternallyNotification) {
            if let data = cloud.data(forKey: Self.planKey),
               let synced = try? JSONDecoder().decode(PlanSettings.self, from: data), synced != plan {
                plan = synced
            }
            if let data = cloud.data(forKey: Self.coursesKey),
               let synced = try? JSONDecoder().decode([Course].self, from: data), synced != courses {
                courses = synced
            }
        }
    }

    var dynamicTypeSize: DynamicTypeSize {
        Self.textSizes[min(max(textSizeIndex, 0), Self.textSizes.count - 1)]
    }

    func increaseText() { textSizeIndex = min(textSizeIndex + 1, Self.textSizes.count - 1) }
    func decreaseText() { textSizeIndex = max(textSizeIndex - 1, 0) }

    var streakReminderTime: Date {
        get {
            Calendar.current.date(bySettingHour: streakReminderMinute / 60, minute: streakReminderMinute % 60, second: 0, of: .now) ?? .now
        }
        set {
            let c = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            streakReminderMinute = (c.hour ?? 21) * 60 + (c.minute ?? 0)
        }
    }

    var reminderTime: Date {
        get {
            Calendar.current.date(bySettingHour: reminderMinute / 60, minute: reminderMinute % 60, second: 0, of: .now) ?? .now
        }
        set {
            let c = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            reminderMinute = (c.hour ?? 19) * 60 + (c.minute ?? 0)
        }
    }
}
