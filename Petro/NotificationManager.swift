import Combine
import Foundation
import UserNotifications

@MainActor
final class NotificationManager: ObservableObject {
    static let intervalOptions = [1, 5, 10, 15, 30, 60]

    @Published var intervalMinutes: Int
    @Published private(set) var permissionStatus: UNAuthorizationStatus = .notDetermined
    @Published private(set) var isEnabled: Bool
    @Published private(set) var message: String?

    private let center: UNUserNotificationCenter
    private let defaults: UserDefaults
    private let notificationID = "chuck-facts-reminder"
    private static let intervalKey = "chuckFactsReminderInterval"
    private static let enabledKey = "chuckFactsReminderEnabled"

    init(
        center: UNUserNotificationCenter = .current(),
        defaults: UserDefaults = .standard
    ) {
        self.center = center
        self.defaults = defaults

        let savedInterval = defaults.integer(forKey: Self.intervalKey)
        self.intervalMinutes = savedInterval > 0 ? savedInterval : 15
        self.isEnabled = defaults.bool(forKey: Self.enabledKey)
    }

    var permissionDescription: String {
        switch permissionStatus {
        case .notDetermined:
            "Дозвіл на сповіщення ще не запитано."
        case .denied:
            "Сповіщення заборонені в налаштуваннях iPhone."
        case .authorized:
            "Дозвіл на сповіщення надано."
        case .provisional:
            "Дозволено тихі сповіщення."
        case .ephemeral:
            "Сповіщення дозволені тимчасово."
        @unknown default:
            "Статус дозволу на сповіщення невідомий."
        }
    }

    var canSendNotifications: Bool {
        switch permissionStatus {
        case .authorized, .provisional, .ephemeral:
            true
        case .notDetermined, .denied:
            false
        @unknown default:
            false
        }
    }

    func refreshPermissionStatus() async {
        let settings = await center.notificationSettings()
        permissionStatus = settings.authorizationStatus
    }

    func restoreSchedule() async {
        await refreshPermissionStatus()

        guard isEnabled else { return }

        // If access was later revoked, stop the timer and explain how to restore access.
        guard canSendNotifications else {
            isEnabled = false
            defaults.set(false, forKey: Self.enabledKey)
            if permissionStatus == .denied {
                message = "Щоб отримувати нагадування, дозвольте сповіщення в налаштуваннях iPhone."
            }
            return
        }

        await scheduleReminder()
    }

    func updateInterval(_ minutes: Int) async {
        intervalMinutes = max(minutes, 1)
        defaults.set(intervalMinutes, forKey: Self.intervalKey)

        if isEnabled {
            await scheduleReminder()
        }
    }

    func requestPermissionAndStart() async {
        message = nil
        await refreshPermissionStatus()

        // The system prompt can only be shown before the user makes a permission choice.
        if permissionStatus == .notDetermined {
            do {
                let granted = try await center.requestAuthorization(
                    options: [.alert, .sound, .badge]
                )
                await refreshPermissionStatus()

                guard granted else {
                    isEnabled = false
                    defaults.set(false, forKey: Self.enabledKey)
                    message = "Дозвіл не надано. Нагадування не заплановано."
                    return
                }
            } catch {
                isEnabled = false
                defaults.set(false, forKey: Self.enabledKey)
                message = "Не вдалося запросити дозвіл на сповіщення."
                return
            }
        }

        guard canSendNotifications else {
            isEnabled = false
            defaults.set(false, forKey: Self.enabledKey)
            message = "Нагадування вимкнені. Дозвольте сповіщення в налаштуваннях iPhone."
            return
        }

        await scheduleReminder()
    }

    func stop() {
        isEnabled = false
        defaults.set(false, forKey: Self.enabledKey)
        // Reusing the identifier replaces the old timer when its interval changes.
        center.removePendingNotificationRequests(withIdentifiers: [notificationID])
        message = "Нагадування вимкнено."
    }

    private func scheduleReminder() async {
        guard canSendNotifications else {
            isEnabled = false
            defaults.set(false, forKey: Self.enabledKey)
            message = "Немає дозволу на сповіщення. Нагадування не заплановано."
            return
        }

        let content = UNMutableNotificationContent()
        content.title = "Chuck Norris Facts"
        content.body = "Час отримати новий факт про Чака Норріса!"
        content.sound = .default

        let seconds = TimeInterval(max(intervalMinutes, 1) * 60)
        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: seconds,
            repeats: true
        )
        let request = UNNotificationRequest(
            identifier: notificationID,
            content: content,
            trigger: trigger
        )

        center.removePendingNotificationRequests(withIdentifiers: [notificationID])

        do {
            try await center.add(request)
            isEnabled = true
            defaults.set(true, forKey: Self.enabledKey)
            defaults.set(intervalMinutes, forKey: Self.intervalKey)
            message = "Нагадування заплановано кожні \(intervalMinutes) хв."
        } catch {
            isEnabled = false
            defaults.set(false, forKey: Self.enabledKey)
            message = "Не вдалося запланувати локальне сповіщення."
        }
    }
}

final class NotificationPresentationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationPresentationDelegate()

    private override init() {}

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        // Show the reminder even when the app is currently in the foreground.
        completionHandler([.banner, .sound, .badge])
    }
}
