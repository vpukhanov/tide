import Foundation
import Testing
import TideShared
@testable import Tide

struct JournalTrendSeriesTests {
    private let start = TideDay(utcDate(2026, 6, 15), in: .gmt)

    @Test func clipsTheRangeAndOnlyConnectsConsecutiveDays() throws {
        let entries = [-1, 0, 1, 3, 4, 6, 7].map { makeCheckIn(on: start.adding($0)) }
        let series = JournalTrendSeries(entries: entries, days: start...start.adding(6))
        let points = try #require(series.plots.first { $0.metric == .mood }).points

        #expect(points.map(\.id) == [0, 1, 3, 4, 6].map { start.adding($0) })
        #expect(points.map(\.segment) == [0, 0, 1, 1, 2])
        #expect(series[start] == entries[1])
        #expect(series[start.adding(-1)] == nil)
        #expect(series.latestDay == start.adding(6))
    }

    @Test func aRangeWithoutEntriesHasNoPoints() {
        let series = JournalTrendSeries(entries: [makeCheckIn(on: start)],
                                        days: start.adding(1)...start.adding(4))

        #expect(series.isEmpty)
        #expect(series.latestDay == nil)
        #expect(series.plots.allSatisfy { $0.points.isEmpty })
    }

    @Test func readoutUsesTheLastRecordedDayInTheRangeWhenTodayIsMissing() {
        let entries = [0, 4, 8].map { makeCheckIn(on: start.adding($0)) }
        let series = JournalTrendSeries(entries: entries, days: start...start.adding(7))
        #expect(series.latestDay == start.adding(4))
    }

    @Test func onlyPlotsAnsweredMetricsAndBreaksTheLineAcrossMissingAnswers() throws {
        let entries = [
            CheckIn(day: start, mood: 3, sleep: 0, revision: 1),
            CheckIn(day: start.adding(1), sleep: 420, revision: 1),
            CheckIn(day: start.adding(2), mood: 4, sleep: 480, revision: 1),
        ]
        let series = JournalTrendSeries(entries: entries, days: start...start.adding(2))
        let mood = try #require(series.plots.first { $0.metric == .mood })
        let sleep = try #require(series.plots.first { $0.metric == .sleep })
        let energy = try #require(series.plots.first { $0.metric == .energy })

        #expect(mood.points.map(\.value) == [3, 4])
        #expect(mood.points.map(\.segment) == [0, 1])
        #expect(mood.ticks == [1, 3, 5])
        #expect(sleep.points.map(\.value) == [0, 420, 480])
        #expect(sleep.points.map(\.segment) == [0, 0, 0])
        #expect(sleep.ticks == [0, 5, 10])
        #expect(sleep.chartValue(420) == 7)
        #expect(energy.points.isEmpty)
    }

    @Test func chartDatesChooseTheNearestDayAndClampThePaddedEdges() {
        let final = start.adding(3)
        let dates = JournalChartDates(days: start...final)

        #expect(dates.day(at: dates.domain.lowerBound) == start)
        #expect(dates.day(at: dates.domain.upperBound) == final)
        #expect(dates.day(at: start.chartDate.addingTimeInterval(12 * 3600 - 1)) == start)
        #expect(dates.day(at: start.chartDate.addingTimeInterval(12 * 3600)) == start.adding(1))
    }

    @Test @MainActor func clearingTheCursorKeepsTheBrowsedHistoryMonth() {
        let cursor = JournalDaySelection()
        cursor.select(start)
        #expect(cursor.selectedDay == start)
        let monthStart = TideDay(utcDate(2026, 6, 1), in: .gmt)
        #expect(cursor.historyMonth == monthStart)

        cursor.select(start.adding(1))
        #expect(cursor.selectedDay == start.adding(1))
        #expect(cursor.historyMonth == monthStart)

        cursor.select(nil)
        #expect(cursor.selectedDay == nil)
        #expect(cursor.historyMonth == monthStart)
    }
}
