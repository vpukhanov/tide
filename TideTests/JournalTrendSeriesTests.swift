import Testing
import TideShared
@testable import Tide

struct JournalTrendSeriesTests {
    private let start = TideDay(utcDate(2026, 6, 15), in: .gmt)

    @Test func clipsTheRangeAndOnlyConnectsConsecutiveDays() {
        let entries = [-1, 0, 1, 3, 4, 6, 7].map { makeCheckIn(on: start.adding($0)) }
        let series = JournalTrendSeries(entries: entries, days: start...start.adding(6))

        #expect(series.points.map(\.id) == [0, 1, 3, 4, 6].map { start.adding($0) })
        #expect(series.points.map(\.segment) == [0, 0, 1, 1, 2])
    }

    @Test func aRangeWithoutEntriesHasNoPoints() {
        let series = JournalTrendSeries(entries: [makeCheckIn(on: start)],
                                        days: start.adding(1)...start.adding(4))

        #expect(series.points.isEmpty)
    }
}
