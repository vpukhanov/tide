import Foundation
import Testing
import TideShared

struct TideDayTests {
    @Test func assignsTheSameInstantToDifferentDaysInDifferentTimeZones() throws {
        let instant = utcDate(2026, 1, 1, hour: 1)
        let west = try #require(TimeZone(secondsFromGMT: -8 * 3600))
        let east = try #require(TimeZone(secondsFromGMT: 9 * 3600))
        let previous = TideDay(instant, in: west)
        let next = TideDay(instant, in: east)

        #expect(previous.key == "2025-12-31")
        #expect(next.key == "2026-01-01")
        #expect(previous < next)
        #expect(previous.chartDate == utcDate(2025, 12, 31))
        #expect(next.date(in: east, hour: 12) == utcDate(2026, 1, 1, hour: 3))
    }

    @Test func calendarArithmeticCrossesLeapDayInBothDirections() {
        let start = TideDay(utcDate(2024, 2, 28), in: TideDay.calendar.timeZone)
        let end = TideDay(utcDate(2024, 3, 1), in: TideDay.calendar.timeZone)

        #expect(start.adding(1).key == "2024-02-29")
        #expect(start.adding(2) == end)
        #expect(end.adding(-2) == start)
        #expect(start.distance(to: end) == 2)
        #expect(end.distance(to: start) == -2)
    }

    @Test func decodesThePersistedCalendarDayShape() throws {
        let data = Data(#"{"year":2024,"month":2,"day":29}"#.utf8)
        let day = try JSONDecoder().decode(TideDay.self, from: data)

        #expect(day.key == "2024-02-29")
        let encoded = try JSONEncoder().encode(day)
        let roundTrip = try JSONDecoder().decode(TideDay.self, from: encoded)
        #expect(roundTrip == day)
    }
}
