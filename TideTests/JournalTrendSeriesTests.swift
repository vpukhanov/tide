import Testing
import TideShared
@testable import Tide

struct JournalTrendSeriesTests {
    private let start = TideDay(utcDate(2026, 6, 15), in: .gmt)

    @Test func clipsTheRangeAndOnlyConnectsConsecutiveDays() {
        let entries = [-1, 0, 1, 3, 4, 6, 7].map { makeCheckIn(on: start.adding($0)) }
        let series = JournalTrendSeries(entries: entries, days: start...start.adding(6))
        let points = series.points(for: .mood)

        #expect(points.map(\.id) == [0, 1, 3, 4, 6].map { start.adding($0) })
        #expect(points.map(\.segment) == [0, 0, 1, 1, 2])
    }

    @Test func aRangeWithoutEntriesHasNoPoints() {
        let series = JournalTrendSeries(entries: [makeCheckIn(on: start)],
                                        days: start.adding(1)...start.adding(4))

        #expect(series.points(for: .mood).isEmpty)
    }

    @Test func onlyPlotsAnsweredMetricsAndBreaksTheLineAcrossMissingAnswers() {
        let entries = [
            CheckIn(day: start, mood: 3, sleep: 0, revision: 1),
            CheckIn(day: start.adding(1), sleep: 420, revision: 1),
            CheckIn(day: start.adding(2), mood: 4, sleep: 480, revision: 1),
        ]
        let series = JournalTrendSeries(entries: entries, days: start...start.adding(2))
        let mood = series.points(for: .mood)
        let sleep = series.points(for: .sleep)

        #expect(mood.map(\.value) == [3, 4])
        #expect(mood.map(\.segment) == [0, 1])
        #expect(sleep.map(\.value) == [0, 420, 480])
        #expect(sleep.map(\.segment) == [0, 0, 0])
        #expect(series.points(for: .energy).isEmpty)
    }
}
