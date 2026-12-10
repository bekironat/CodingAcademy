import Foundation
import StudyCore
import UserNotifications

/// One reminder per upcoming day that still has work left, written from the projected plans.
/// Rescheduled whenever progress or settings change, so a finished day gets no reminder.
enum Reminders {
    private static let prefix = "study-reminder-"

    static func requestAuthorization() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func reschedule(_ snapshot: StudySnapshot, enabled: Bool, minuteOfDay: Int, calendar: Calendar = .current) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: pending)
        guard enabled else { return }
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }

        let now = Date.now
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
}
