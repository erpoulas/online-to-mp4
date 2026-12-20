import Foundation
import UserNotifications

final class NotificationService: NSObject, UNUserNotificationCenterDelegate, Sendable {
    static let shared = NotificationService()

    func activate() {
        UNUserNotificationCenter.current().delegate = self
    }

    func requestPermission() async {
        // A refusal is fine: downloads work without notifications.
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    }

    func downloadFinished(title: String) async {
        let content = UNMutableNotificationContent()
        content.title = "Download finished"
        content.body = title
        content.sound = .default
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        try? await UNUserNotificationCenter.current().add(request)
    }

    /// Show the banner even when the app is in front.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
