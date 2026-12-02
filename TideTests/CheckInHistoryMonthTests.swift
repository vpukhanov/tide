import Testing
import TideShared
@testable import Tide

struct CheckInHistoryMonthTests {
    @Test func listsDaysNewestFirstFromTheFirstCheckInAndHidesTodayUntilSaved() {
        let first = day(2026, 6, 12)
        let today = day(2026, 6, 15)
        let firstEntry = makeCheckIn(on: first)
        let latestEntry = makeCheckIn(on: today.adding(-1))
        let entries = [firstEntry, latestEntry]
        let month = CheckInHistoryMonth(entries: entries, today: today, anchor: nil)

        #expect(month.rows.map(\.day) == [today.adding(-1), today.adding(-2), first])
        #expect(month.rows.map(\.entry) == [latestEntry, nil, firstEntry])

        let todayEntry = makeCheckIn(on: today)
        let updated = CheckInHistoryMonth(entries: entries + [todayEntry], today: today, anchor: nil)
        #expect(updated.rows.first?.entry == todayEntry)
    }

    @Test func clampsMonthAnchorsAndReturnsToTheCurrentMonthWithANilAnchor() {
        let first = day(2025, 12, 30)
        let today = day(2026, 2, 1)
        let entries = [makeCheckIn(on: first)]
        let oldest = CheckInHistoryMonth(entries: entries, today: today, anchor: first.adding(-31))
        let current = CheckInHistoryMonth(entries: entries, today: today, anchor: today.adding(31))

        #expect(oldest.displayedMonth == day(2025, 12, 1))
        #expect(oldest.isCurrentMonth == false)
        #expect(oldest.previousMonth == nil)
        #expect(oldest.nextMonth == day(2026, 1, 1))
        #expect(oldest.rows.map(\.day) == [first.adding(1), first])
        #expect(current.displayedMonth == today)
        #expect(current.isCurrentMonth)
        #expect(current.previousMonth == day(2026, 1, 1))
        #expect(current.nextMonth == nil)
        #expect(current.rows.isEmpty)

        let middle = CheckInHistoryMonth(entries: entries, today: today, anchor: current.previousMonth)
        #expect(middle.rows.first?.day == day(2026, 1, 31))
        #expect(middle.rows.last?.day == day(2026, 1, 1))
        #expect(middle.rows.allSatisfy { $0.entry == nil })
        #expect(middle.nextMonth == today)
        #expect(middle.anchor(for: today) == nil)
        #expect(middle.anchor(for: oldest.displayedMonth) == oldest.displayedMonth)
    }

    @Test func listsOnlyDistinctMonthsWithCheckInsNewestFirst() {
        let today = day(2026, 6, 15)
        let entries = [day(2025, 12, 30), day(2026, 4, 3), day(2026, 4, 28)].map {
            makeCheckIn(on: $0)
        }
        let month = CheckInHistoryMonth(entries: entries, today: today, anchor: nil)

        #expect(month.monthsWithEntries == [day(2026, 4, 1), day(2025, 12, 1)])
        #expect(month.previousMonth == day(2026, 5, 1))
    }

    @Test func showsRecordedFutureDaysAsReadOnlyButSkipsFutureGaps() {
        let today = day(2024, 2, 27)
        let first = today.adding(-1)
        let future = day(2024, 2, 29)
        let entries = [makeCheckIn(on: first), makeCheckIn(on: future)]
        let month = CheckInHistoryMonth(entries: entries, today: today, anchor: nil)

        #expect(month.rows.map(\.day) == [future, first])
        #expect(month.rows.map(\.isReadOnly) == [true, false])
    }

    @Test func emptyHistoryKeepsTheCurrentMonthWithoutNavigation() {
        let today = day(2026, 6, 15)
        let month = CheckInHistoryMonth(entries: [], today: today, anchor: day(2026, 5, 1))

        #expect(month.displayedMonth == day(2026, 6, 1))
        #expect(month.previousMonth == nil)
        #expect(month.nextMonth == nil)
        #expect(month.rows.isEmpty)
    }

    private func day(_ year: Int, _ month: Int, _ day: Int) -> TideDay {
        TideDay(utcDate(year, month, day), in: .gmt)
    }
}
