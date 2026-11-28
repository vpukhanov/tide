import UserNotifications

@MainActor
protocol ReminderNotificationCenter: AnyObject {
    func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool
    func reminderAuthorizationStatus() async -> UNAuthorizationStatus
    func pendingNotificationRequests() async -> [UNNotificationRequest]
    func add(_ request: UNNotificationRequest) async throws
    func removePendingNotificationRequests(withIdentifiers identifiers: [String])
    func removeDeliveredNotifications(withIdentifiers identifiers: [String])
}

extension UNUserNotificationCenter: ReminderNotificationCenter {
    func reminderAuthorizationStatus() async -> UNAuthorizationStatus {
        await notificationSettings().authorizationStatus
    }
}

#if DEBUG
@MainActor
final class SampleReminderNotificationCenter: ReminderNotificationCenter {
    private var pendingRequests: [String: UNNotificationRequest] = [:]

    func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool { true }

    func reminderAuthorizationStatus() async -> UNAuthorizationStatus { .authorized }

    func pendingNotificationRequests() async -> [UNNotificationRequest] {
        Array(pendingRequests.values)
    }

    func add(_ request: UNNotificationRequest) async throws {
        pendingRequests[request.identifier] = request
    }

    func removePendingNotificationRequests(withIdentifiers identifiers: [String]) {
        for identifier in identifiers {
            pendingRequests.removeValue(forKey: identifier)
        }
    }

    func removeDeliveredNotifications(withIdentifiers identifiers: [String]) {}
}
#endif
