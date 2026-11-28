#if DEBUG
import Testing
import UserNotifications
@testable import Tide

@MainActor
struct SampleReminderNotificationCenterTests {
    @Test func grantsPermissionWithinSampleMode() async throws {
        let center = SampleReminderNotificationCenter()

        let granted = try await center.requestAuthorization(options: [.alert, .sound])
        let status = await center.reminderAuthorizationStatus()

        #expect(granted)
        #expect(status == .authorized)
    }

    @Test func replacesAndRemovesRequestsInItsOwnQueue() async throws {
        let center = SampleReminderNotificationCenter()
        let anotherCenter = SampleReminderNotificationCenter()
        try await center.add(request(id: "first", title: "Original"))
        try await center.add(request(id: "second", title: "Unchanged"))
        try await center.add(request(id: "first", title: "Updated"))

        let pending = await center.pendingNotificationRequests()
        #expect(pending.count == 2)
        #expect(pending.first { $0.identifier == "first" }?.content.title == "Updated")

        center.removePendingNotificationRequests(withIdentifiers: ["first"])

        let remaining = await center.pendingNotificationRequests()
        let unrelated = await anotherCenter.pendingNotificationRequests()
        #expect(remaining.map(\.identifier) == ["second"])
        #expect(unrelated.isEmpty)
    }

    private func request(id: String, title: String) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = title
        return UNNotificationRequest(identifier: id, content: content, trigger: nil)
    }
}
#endif
