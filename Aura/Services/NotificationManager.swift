import Foundation
import UserNotifications

enum NotificationManager {
    private static let prefix = "aura.reminder."

    @discardableResult
    static func requestAuthorization() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func clearAll() async {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    /// Spreads N affirmation reminders evenly through the day. Re-run on every app launch
    /// so the texts rotate.
    static func reschedule(settings: ReminderSettings, pool: [String], name: String) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        center.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier).filter { $0.hasPrefix(prefix) })

        let status = await center.notificationSettings().authorizationStatus
        guard settings.enabled, !pool.isEmpty, status == .authorized || status == .provisional else { return }

        let count = max(1, min(settings.perDay, 12))
        let startMin = settings.startHour * 60
        let endMin = max(settings.endHour * 60, startMin + 60)
        let span = endMin - startMin
        let titles = ["✨ Your affirmation", "🌙 Pause & breathe", "💫 Remember who you are", "🔥 Say it like you mean it", "🌸 A reminder for you"]
        let shuffled = pool.shuffled()

        for i in 0..<count {
            let minute = count == 1 ? startMin : startMin + span * i / (count - 1)
            var comps = DateComponents()
            comps.hour = minute / 60
            comps.minute = minute % 60
            let content = UNMutableNotificationContent()
            let firstName = name.split(separator: " ").first.map(String.init) ?? ""
            content.title = firstName.isEmpty ? titles[i % titles.count] : "\(titles[i % titles.count]), \(firstName)"
            content.body = shuffled[i % shuffled.count]
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            try? await center.add(UNNotificationRequest(identifier: "\(prefix)\(i)", content: content, trigger: trigger))
        }

        if settings.nightReminder {
            var comps = DateComponents()
            comps.hour = settings.nightHour
            comps.minute = 0
            let content = UNMutableNotificationContent()
            content.title = "🌙 Sleep reprogramming"
            content.body = "Put your headphones on and let tonight's subliminal work while you drift off."
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            try? await center.add(UNNotificationRequest(identifier: "\(prefix)night", content: content, trigger: trigger))
        }
    }
}
