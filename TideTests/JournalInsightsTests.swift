import Testing
import TideShared
@testable import Tide

struct JournalInsightsTests {
    private let lastCheckIn = TideDay(utcDate(2026, 6, 15), in: .gmt)

    @Test func cardsAndHighlightUseTodaysComparisonWindow() throws {
        let today = lastCheckIn.adding(3)
        let insights = JournalInsights(entries: entries, today: today, highlightedID: "mood-higher")

        #expect(insights.observations.map(\.id) == ["mood-higher"])
        let highlight = try #require(insights.highlight)
        #expect(highlight.comparisonDays.upperBound == today)
    }

    @Test func cardsAndHighlightExpireTogetherAfterThreeDays() {
        let insights = JournalInsights(entries: entries, today: lastCheckIn.adding(4), highlightedID: "mood-higher")

        #expect(insights.observations.isEmpty)
        #expect(insights.highlight == nil)
    }

    @Test func anUpdatedEntryCanRemoveTheHighlightedInsight() {
        let today = lastCheckIn
        let updated = entries.map { entry in
            entry.day >= today.adding(-6) ? makeCheckIn(on: entry.day) : entry
        }
        let insights = JournalInsights(entries: updated, today: today, highlightedID: "mood-higher")

        #expect(insights.highlight == nil)
    }

    private var entries: [CheckIn] {
        (-27 ... -14).map { makeCheckIn(on: lastCheckIn.adding($0)) }
            + (-13 ... 0).map { makeCheckIn(on: lastCheckIn.adding($0), mood: 5) }
    }
}
