import Foundation
import StudyCore
import UserNotifications

/// One reminder per upcoming day that still has work left, written from the projected plans.
/// Rescheduled whenever progress or settings change, so a finished day gets no reminder.
enum Reminders {
    private static let prefix = "study-reminder-"
    private static let streakPrefix = "streak-reminder-"

    static func requestAuthorization() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    /// `streakMinute` adds an evening nudge on days the streak isn't kept yet (nil for none).
    static func reschedule(_ snapshot: StudySnapshot, enabled: Bool, minuteOfDay: Int, streakMinute: Int? = nil,
                           calendar: Calendar = .current) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests().map(\.identifier)
            .filter { $0.hasPrefix(prefix) || $0.hasPrefix(streakPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: pending)
        guard enabled else { return }
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }

        let now = Date.now
        if let streakMinute {
            await scheduleStreakNudges(snapshot, minuteOfDay: streakMinute, now: now, calendar: calendar)
        }
        for entry in snapshot.days where !entry.isComplete && !entry.items.isEmpty {
            var components = DateComponents(year: entry.day.year, month: entry.day.month, day: entry.day.day,
                                            hour: minuteOfDay / 60, minute: minuteOfDay % 60)
            components.calendar = calendar
            guard let fireDate = calendar.date(from: components), fireDate > now else { continue }

            let remaining = entry.items.filter { !$0.isDone }
            let minutes = remaining.reduce(0) { $0 + $1.minutes }
            let content = UNMutableNotificationContent()
            content.title = entry.doneMinutes > 0 ? "Finish today's \(snapshot.languageName) study"
                                                  : "Time for today's \(snapshot.languageName) study"
            if let first = remaining.first {
                let more = remaining.count > 1 ? " and \(remaining.count - 1) more" : ""
                content.body = "\(minutes) min left: \(first.label.isEmpty ? first.title : "\(first.label) · \(first.title)")\(more)."
            }
            if entry.streak > 0 {
                content.subtitle = "Keep your \(entry.streak)-day streak going"
            }
            content.sound = .default
            content.userInfo = ["url": "codingacademy://today"]
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: prefix + entry.day.description, content: content, trigger: trigger))
        }
    }

    /// "Your 12-day streak ends tonight": only for days with a streak that isn't kept yet.
    /// Later days are written assuming nothing more is studied, and rewritten after every change,
    /// so studying today removes tonight's nudge.
    private static func scheduleStreakNudges(_ snapshot: StudySnapshot, minuteOfDay: Int, now: Date,
                                             calendar: Calendar) async {
        let center = UNUserNotificationCenter.current()
        for entry in snapshot.days where entry.streak > 0 && !entry.streakKept && !entry.items.isEmpty {
            var components = DateComponents(year: entry.day.year, month: entry.day.month, day: entry.day.day,
                                            hour: minuteOfDay / 60, minute: minuteOfDay % 60)
            components.calendar = calendar
            guard let fireDate = calendar.date(from: components), fireDate > now else { continue }
            let content = UNMutableNotificationContent()
            let days = entry.streak == 1 ? "1-day" : "\(entry.streak)-day"
            if entry.freezes > 0 {
                content.title = "Keep your \(days) streak"
                content.body = "\(entry.streakMinimum) minutes of \(snapshot.languageName) keeps it going. Otherwise a streak freeze covers today."
            } else {
                content.title = "Your \(days) streak ends tonight"
                content.body = "Just \(entry.streakMinimum) minutes of \(snapshot.languageName) keeps it alive."
            }
            content.sound = .default
            content.userInfo = ["url": "codingacademy://today"]
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: streakPrefix + entry.day.description, content: content, trigger: trigger))
        }
    }
}
