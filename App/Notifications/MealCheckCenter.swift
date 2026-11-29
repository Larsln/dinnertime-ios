import DinnertimeKit
import Foundation
import UserNotifications

/// Plans the local notifications that ask how the meals of a day were, and reads what a tapped one asks for.
enum MealCheckCenter {
    private static let category = "mealCheck"
    private static let rateAction = "mealCheck.rate"
    private static let notCookedAction = "mealCheck.notCooked"
    private static let identifierPrefix = "mealCheck-"
    private static let entryKey = "mealCheckEntryID"

    /// Tells the system which answers a notification about a meal offers.
    static func register() {
        let rate = UNNotificationAction(identifier: rateAction, title: String(localized: "Rate"), options: .foreground)
        let notCooked = UNNotificationAction(identifier: notCookedAction, title: String(localized: "Not cooked today"), options: .foreground)
        let checks = UNNotificationCategory(identifier: category, actions: [rate, notCooked], intentIdentifiers: [])
        UNUserNotificationCenter.current().setNotificationCategories([checks])
    }

    /// Replaces the planned notifications by one for each reminder.
    static func schedule(_ reminders: [MealCheckReminder]) async {
        let center = UNUserNotificationCenter.current()
        let planned = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(identifierPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: planned)
        for reminder in reminders {
            try? await center.add(request(for: reminder))
        }
    }

    /// What a tapped notification with this `userInfo` asks for; `nil` for notifications of another kind.
    static func request(for userInfo: [AnyHashable: Any], action: String) -> MealCheckRequest? {
        guard let entryID = userInfo[entryKey] as? Int else {
            return nil
        }
        switch action {
        case rateAction: return MealCheckRequest(entryID: entryID, intent: .rate)
        case notCookedAction: return MealCheckRequest(entryID: entryID, intent: .notCooked)
        default: return MealCheckRequest(entryID: entryID, intent: .open)
        }
    }

    private static func request(for reminder: MealCheckReminder) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = String(localized: "How was the meal?")
        content.body = reminder.titles.formatted(.list(type: .and))
        content.sound = .default
        content.categoryIdentifier = category
        content.userInfo = [entryKey: reminder.entryID]
        let moment = DateComponents(year: reminder.day.year, month: reminder.day.month, day: reminder.day.day, hour: reminder.time.hour, minute: reminder.time.minute)
        let trigger = UNCalendarNotificationTrigger(dateMatching: moment, repeats: false)
        return UNNotificationRequest(identifier: identifierPrefix + reminder.day.description, content: content, trigger: trigger)
    }
}
