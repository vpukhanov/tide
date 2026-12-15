#if DEBUG
import AppIntentsTesting
import Foundation
import Testing
import XCUIAutomation

let tide = IntentDefinitions(bundleIdentifier: "ru.pukhanov.Tide")

@MainActor
@discardableResult
func launchSampleJournal() throws -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments = ["--sample-check-ins"]
    app.launch()
    try #require(app.buttons["today-check-in"].waitForExistence(timeout: 10))
    return app
}

@MainActor
struct TideIntentTests {
    // Run the actions in one session so a second launch can't interrupt a foreground handoff.
    @Test func journalActions() async throws {
        let app = try launchSampleJournal()
        try await checkReadResults(in: app)
        try await checkOpeningDays(in: app)
        try await checkCancellingDraft(in: app)
    }

    private func checkReadResults(in app: XCUIApplication) async throws {
        let statusResult = try await tide.intents["CheckInStatusIntent"].makeIntent().run()
        let status: AnyTransientAppEntity = try statusResult.value
        try tide.transientEntities["CheckInStatus"].isInstance(status)
        let saved: Bool = try status.isSaved
        let count: Int = try status.answeredCount
        #expect(saved)
        #expect(count == 5)

        let energy = tide.enums["TrendMetric"].makeCase("energy")
        let trendResult = try await tide.intents["GetTrendIntent"].makeIntent(metric: energy).run()
        let report: AnyTransientAppEntity = try trendResult.value
        try tide.transientEntities["TrendReport"].isInstance(report)
        let metric: AnyAppEnum = try report.metric
        let summary: String = try report.summary
        #expect(metric == energy)
        #expect(!summary.isEmpty)
        #expect(!app.buttons["check-in-save"].exists)
    }

    // The sample journal has distinct mood values today and yesterday.
    private func checkOpeningDays(in app: XCUIApplication) async throws {
        let cancel = app.buttons["check-in-cancel"]
        for (identifier, mood) in [("OpenCheckInIntent", 4), ("OpenYesterdayIntent", 5)] {
            try await tide.intents[identifier].makeIntent().run()
            try #require(cancel.waitForExistence(timeout: 5))
            #expect(app.buttons["metric-mood-\(mood)"].isSelected)
            cancel.tap()
            try #require(cancel.waitForNonExistence(timeout: 5))
        }
    }

    private func checkCancellingDraft(in app: XCUIApplication) async throws {
        let date = try #require(Calendar.current.date(byAdding: .day, value: -2, to: .now))
        let low = tide.enums["DailyEnergy"].makeCase("2")
        let draft = tide.intents["PrepareCheckInIntent"].makeIntent(
            date: date, sleep: Duration.seconds(440 * 60), energy: low
        )
        try await draft.run()
        let cancel = app.buttons["check-in-cancel"]
        try #require(cancel.waitForExistence(timeout: 5))
        #expect(app.buttons["metric-energy-2"].isSelected)
        cancel.tap()
        try #require(cancel.waitForNonExistence(timeout: 5))

        try await tide.intents["OpenCheckInOnDateIntent"].makeIntent(date: date).run()
        try #require(cancel.waitForExistence(timeout: 5))
        try #require(app.buttons["metric-energy-2"].exists)
        #expect(!app.buttons["metric-energy-2"].isSelected)
        #expect(!app.buttons["metric-mood-4"].isSelected)
    }
}
#endif
