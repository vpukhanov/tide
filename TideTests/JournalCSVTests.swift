import Testing
import TideShared
@testable import Tide

struct JournalCSVTests {
    @Test func exportsTheInclusiveDateRangeInOrderAndLeavesUnansweredFieldsBlank() {
        let day = TideDay(utcDate(2026, 6, 5), in: TideDay.calendar.timeZone)
        let start = CheckIn(day: day, energy: 2, irritability: 1, sleep: 0, revision: 1)
        let end = CheckIn(day: day.adding(1), mood: 5, restedness: 3, sleep: 480, revision: 4)
        let entries = [makeCheckIn(on: day.adding(2)), end, start, makeCheckIn(on: day.adding(-1))]
        let export = JournalCSV(entries: entries, days: start.day...end.day)

        #expect(String(decoding: export.data, as: UTF8.self) ==
            "date,mood,energy,irritability,restedness,sleep_minutes\r\n" +
            "2026-06-05,,2,1,,0\r\n" +
            "2026-06-06,5,,,3,480\r\n")
    }

    @Test func aRangeWithNoCheckInsHasNoRows() {
        let day = TideDay(utcDate(2026, 6, 5), in: TideDay.calendar.timeZone)
        let entries = [makeCheckIn(on: day.adding(-1)), makeCheckIn(on: day.adding(1))]

        #expect(JournalCSV(entries: entries, days: day...day).entries.isEmpty)
    }
}
