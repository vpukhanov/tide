import Foundation
import Testing
@testable import Tide

struct SleepSessionTests {
    private let midnight = utcDate(2026, 6, 15)

    private var wakingDay: Range<Date> { midnight..<midnight.addingTimeInterval(24 * 3600) }

    // Offsets are minutes from the start of the waking day.
    private func record(_ start: Int, _ end: Int) -> DateInterval {
        DateInterval(start: midnight.addingTimeInterval(Double(start) * 60),
                     end: midnight.addingTimeInterval(Double(end) * 60))
    }

    @Test func mergesOverlappingStagesAndExcludesAwakeTimeAtTheGroupingBoundary() {
        let records = [record(270, 420), record(-60, 180), record(-120, 120), record(30, 60)]

        #expect(SleepSession.mainDuration(in: records, wakingBetween: wakingDay) == 450)
    }

    @Test func separatesSessionsMoreThanNinetyMinutesApartAndSelectsTheLongest() {
        let records = [record(271, 330), record(630, 750), record(-120, 180)]

        #expect(SleepSession.mainDuration(in: records, wakingBetween: wakingDay) == 300)
    }

    @Test func selectsByWakeDayEvenWhenSleepStartsThePreviousDay() {
        let records = [record(-700, -300), record(-120, 0), record(1100, 1440)]

        #expect(SleepSession.mainDuration(in: records, wakingBetween: wakingDay) == 120)
    }

    @Test func returnsNoDurationWhenNoSessionEndsWithinTheWakeDay() {
        #expect(SleepSession.mainDuration(in: [], wakingBetween: wakingDay) == nil)
        #expect(SleepSession.mainDuration(in: [record(1000, 1440)], wakingBetween: wakingDay) == nil)
    }

    @Test func roundsSleepMinutesAndCapsTheResultAtOneDay() {
        let short = DateInterval(start: midnight, duration: 91)
        #expect(SleepSession.mainDuration(in: [short], wakingBetween: wakingDay) == 2)
        #expect(SleepSession.mainDuration(in: [record(-1440, 1)], wakingBetween: wakingDay) == 1440)
    }
}
