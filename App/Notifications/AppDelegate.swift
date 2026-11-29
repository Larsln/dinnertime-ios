import DinnertimeKit
import UIKit
import UserNotifications

/// Receives the events the system only hands to the application delegate: finished background transfers and tapped notifications.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        MealCheckCenter.register()
        ImportWaitCenter.shared.resume()
        KeyboardBar.shared.install()
        return true
    }

    func application(_ application: UIApplication, handleEventsForBackgroundURLSession identifier: String, completionHandler: @escaping () -> Void) {
        ImportWaitCenter.shared.attach(identifier: identifier, completion: completionHandler)
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo
        let destination = ImportNotice.destination(for: userInfo)
        let check = MealCheckCenter.request(for: userInfo, action: response.actionIdentifier)
        Task { @MainActor in
            if let check {
                MealCheckRouter.shared.request = check
            } else {
                ImportRouter.shared.destination = destination
            }
        }
        completionHandler()
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
}
