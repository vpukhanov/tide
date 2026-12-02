import Foundation
import SwiftData
import Testing
import TideShared
import UserNotifications
@testable import Tide

@MainActor
struct DailyReminderTests {
    @Test func skipsCheckedInDaysButStillSchedulesTheFollowingDays() {
        let now = utcDate(2026, 6, 15, hour: 18)
        let calendar = TideDay.calendar
        let today = TideDay(now, in: calendar.timeZone)

        let dates = DailyReminder.scheduledDates(after: now, minuteOfDay: 20 * 60, calendar: calendar) {
            $0 == today || $0 == today.adding(2)
        }

        #expect(Array(dates.prefix(2)) == [utcDate(2026, 6, 16, hour: 20), utcDate(2026, 6, 18, hour: 20)])
    }

    @Test func schedulesTodayOnlyWhenTheSelectedTimeIsStillAhead() {
        let now = utcDate(2026, 6, 15, hour: 20)
        let calendar = TideDay.calendar
        let upcoming = DailyReminder.scheduledDates(after: now, minuteOfDay: 20 * 60 + 15, calendar: calendar) {
            _ in false
        }
        let passed = DailyReminder.scheduledDates(after: now, minuteOfDay: 20 * 60, calendar: calendar) { _ in false }

        #expect(upcoming.first == now.addingTimeInterval(15 * 60))
        #expect(passed.first == utcDate(2026, 6, 16, hour: 20))
    }

    @Test func keepsTheSelectedLocalTimeAcrossDaylightSavingChanges() throws {
        var calendar = TideDay.calendar
        calendar.timeZone = try #require(TimeZone(identifier: "America/Los_Angeles"))
        let now = utcDate(2026, 3, 7, hour: 12)
        let dates = DailyReminder.scheduledDates(after: now, minuteOfDay: 12 * 60, calendar: calendar) { _ in false }

        #expect(Array(dates.prefix(2)) == [utcDate(2026, 3, 7, hour: 20), utcDate(2026, 3, 8, hour: 19)])
    }

    @Test func enablingSchedulesAndSavingRemovesOnlyThatDaysReminder() async throws {
        let fixture = try Fixture()
        let reminder = fixture.reminder
        reminder.setEnabled(true)
        await reminder.waitForUpdates()

        #expect(fixture.center.authorizationRequests == 1)
        #expect(fixture.center.pending.count == 60)
        #expect(reminder.shouldPresent(fixture.todayIdentifier))

        let draft = makeCheckInDraft(answers: CheckInAnswers(energy: 3))
        _ = try fixture.store.save(draft, on: fixture.today, today: fixture.today)
        reminder.checkInSaved(on: fixture.today)
        await reminder.waitForUpdates()

        #expect(reminder.shouldPresent(fixture.todayIdentifier) == false)
        #expect(fixture.center.pending[fixture.todayIdentifier] == nil)
        #expect(fixture.center.pending.count == 59)
        #expect(fixture.center.removedDelivered == [fixture.todayIdentifier])
    }

    @Test func disablingDuringAnEnqueueRemovesTheStaleRequestAndKeepsUnrelatedNotifications() async throws {
        let fixture = try Fixture()
        let reminder = fixture.reminder
        fixture.center.pending["unrelated"] = UNNotificationRequest(
            identifier: "unrelated", content: UNMutableNotificationContent(), trigger: nil
        )
        fixture.center.onNextAdd = { reminder.setEnabled(false) }

        reminder.setEnabled(true)
        await reminder.waitForUpdates()

        #expect(reminder.isEnabled == false)
        #expect(reminder.shouldPresent(fixture.todayIdentifier) == false)
        #expect(Set(fixture.center.pending.keys) == ["unrelated"])
    }

    @Test func updatesRequestsWhenTimeOrInterruptionLevelChanges() async throws {
        let fixture = try Fixture()
        let reminder = fixture.reminder
        reminder.setEnabled(true)
        await reminder.waitForUpdates()
        reminder.minuteOfDay = 21 * 60 + 15
        reminder.isTimeSensitive = true
        await reminder.waitForUpdates()

        let request = try #require(fixture.center.pending[fixture.todayIdentifier])
        let trigger = try #require(request.trigger as? UNCalendarNotificationTrigger)
        #expect(trigger.dateComponents.hour == 21)
        #expect(trigger.dateComponents.minute == 15)
        #expect(request.content.interruptionLevel == .timeSensitive)
    }

    @Test func revokedPermissionClearsTideRequests() async throws {
        let fixture = try Fixture()
        let reminder = fixture.reminder
        reminder.setEnabled(true)
        await reminder.waitForUpdates()

        fixture.center.authorizationStatus = .denied
        reminder.refresh()
        await reminder.waitForUpdates()

        #expect(reminder.status == .needsPermission)
        #expect(fixture.center.pending.isEmpty)
    }

    @Test func failedTimeChangeDropsTheStaleRequestAndRetriesOnRefresh() async throws {
        let fixture = try Fixture()
        let reminder = fixture.reminder
        reminder.setEnabled(true)
        await reminder.waitForUpdates()

        fixture.center.failingIdentifiers = [fixture.todayIdentifier]
        reminder.minuteOfDay = 21 * 60
        await reminder.waitForUpdates()
        #expect(reminder.status == .failed)
        #expect(fixture.center.pending[fixture.todayIdentifier] == nil)

        fixture.center.failingIdentifiers.removeAll()
        reminder.refresh()
        await reminder.waitForUpdates()
        let trigger = try #require(fixture.center.pending[fixture.todayIdentifier]?.trigger as? UNCalendarNotificationTrigger)
        #expect(reminder.status == .ready)
        #expect(trigger.dateComponents.hour == 21)
    }

    @Test func anUnreadableJournalSuppressesForegroundReminders() async throws {
        struct StoreUnavailable: Error {}
        let store = CheckInStore(makeContainer: { throw StoreUnavailable() })
        let fixture = try Fixture(store: store)
        fixture.reminder.setEnabled(true)
        await fixture.reminder.waitForUpdates()

        try #require(store.loadFailed)
        #expect(fixture.reminder.shouldPresent(fixture.todayIdentifier) == false)
    }

    @MainActor
    private final class Fixture {
        let center = NotificationCenterStub()
        let now = utcDate(2026, 6, 15, hour: 18)
        let store: CheckInStore
        let reminder: DailyReminder
        private let defaultsDomain = "tide-reminder-tests-\(UUID())"

        init(store: CheckInStore? = nil) throws {
            let store = store ?? CheckInStore(makeContainer: {
                let schema = CheckInStore.schema
                let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
                return try ModelContainer(for: schema, configurations: config)
            })
            let defaults = try #require(UserDefaults(suiteName: defaultsDomain))
            self.store = store
            reminder = DailyReminder(store: store, defaults: defaults, center: center,
                                     now: { [now] in now }, calendar: { TideDay.calendar })
        }

        var today: TideDay { TideDay(now, in: .gmt) }
        var todayIdentifier: String { "daily-check-in.\(today.key)" }

        deinit { UserDefaults.standard.removePersistentDomain(forName: defaultsDomain) }
    }

    @MainActor
    private final class NotificationCenterStub: ReminderNotificationCenter {
        private struct AddError: Error {}

        var authorizationStatus: UNAuthorizationStatus = .authorized
        var pending: [String: UNNotificationRequest] = [:]
        var removedDelivered: [String] = []
        var failingIdentifiers: Set<String> = []
        var onNextAdd: (() -> Void)?
        var authorizationRequests = 0

        func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool {
            authorizationRequests += 1
            return authorizationStatus == .authorized
        }

        func reminderAuthorizationStatus() async -> UNAuthorizationStatus { authorizationStatus }

        func pendingNotificationRequests() async -> [UNNotificationRequest] { Array(pending.values) }

        func add(_ request: UNNotificationRequest) async throws {
            let onAdd = onNextAdd
            onNextAdd = nil
            onAdd?()
            guard !failingIdentifiers.contains(request.identifier) else { throw AddError() }
            pending[request.identifier] = request
        }

        func removePendingNotificationRequests(withIdentifiers identifiers: [String]) {
            for identifier in identifiers { pending.removeValue(forKey: identifier) }
        }

        func removeDeliveredNotifications(withIdentifiers identifiers: [String]) {
            removedDelivered.append(contentsOf: identifiers)
        }
    }
}
