import Foundation
import UserNotifications

enum Notifications {
    static let center = UNUserNotificationCenter.current()
    static let reminderPrefix = "class-"

    @discardableResult
    static func requestPermission() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func post(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let req = UNNotificationRequest(identifier: "change-\(UUID().uuidString)", content: content, trigger: nil)
        center.add(req)
    }

    /// Programeaza amintiri inainte de fiecare ora din urmatoarele 14 zile
    /// (iOS permite cel mult 64 de notificari programate).
    @MainActor
    static func scheduleReminders(store: Store) async {
        let pending = await center.pendingNotificationRequests()
        center.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier).filter { $0.hasPrefix(reminderPrefix) })

        let minutes = store.remindMinutes
        guard minutes > 0, store.selection != nil else { return }

        let now = Date()
        var day = Cal.startOfDay(now)
        var count = 0
        for _ in 0..<14 {
            for e in store.entries(on: day) {
                guard count < 60,
                      let start = Cal.calendar.date(bySettingHour: e.s, minute: 0, second: 0, of: day) else { continue }
                let fire = start.addingTimeInterval(TimeInterval(-minutes * 60))
                guard fire > now else { continue }

                let content = UNMutableNotificationContent()
                content.title = "\(e.title) în \(minutes) min"
                var parts = ["\(Kind.name(e.k)) \(e.s):00–\(e.e):00"]
                if let r = e.r { parts.append("sala \(r)") }
                content.body = parts.joined(separator: " · ")
                content.sound = .default

                let comps = Cal.calendar.dateComponents(in: Cal.tz, from: fire)
                let trigger = UNCalendarNotificationTrigger(
                    dateMatching: DateComponents(year: comps.year, month: comps.month, day: comps.day,
                                                 hour: comps.hour, minute: comps.minute),
                    repeats: false)
                let id = "\(reminderPrefix)\(Cal.iso(day))-\(e.id)"
                try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
                count += 1
            }
            day = Cal.add(days: 1, to: day)
        }
    }
}
