import Foundation
import Testing
import TideShared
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
}
