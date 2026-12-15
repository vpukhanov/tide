import AppIntents
import Foundation
import SwiftData
import Testing
import TideShared
@testable import Tide

struct JournalReadIntentTests {
    private let today = TideDay(utcDate(2026, 6, 15), in: .gmt)

    @Test func statusDistinguishesAnEmptyJournalFromSavedEntriesWithoutExposingAnswers() {
        let missing = CheckInStatus(day: today, entry: nil)
        #expect(!missing.isSaved)
        #expect(missing.answeredCount == 0)

        let medicationOnly = CheckInStatus(day: today, entry: CheckIn(day: today, medications: [], revision: 1))
        #expect(medicationOnly.isSaved)
        #expect(medicationOnly.answeredCount == 0)

        let partial = CheckInStatus(day: today, entry: CheckIn(day: today, energy: 2, sleep: 0, revision: 1))
        let other = CheckInStatus(day: today, entry: CheckIn(day: today, mood: 3, sleep: 400, revision: 2))
        #expect(partial.isSaved)
        #expect(partial.answeredCount == 2)
        #expect(partial.displayRepresentation == other.displayRepresentation)
        #expect(TideDay(partial.date) == today)

        let complete = CheckInStatus(day: today, entry: makeCheckIn(on: today))
        #expect(complete.isSaved)
        #expect(complete.answeredCount == Metric.allCases.count)
    }

    @Test func trendsOnlyReportTheRequestedMeasurementWithinTheComparisonPeriod() throws {
        let paired = (-28...1).map { offset in
            makeCheckIn(on: today.adding(offset), energy: offset < -13 ? 2 : 4, sleep: offset < -13 ? 480 : 390)
        }
        let energyOnly = paired.map { CheckIn(day: $0.day, energy: $0.energy, revision: 1) }
        #expect(InsightEngine.observations(in: paired, through: today).first?.id == "sleep-energy")

        let report = TrendReport(metric: .energy, entries: paired, through: today)
        let isolated = TrendReport(metric: .energy, entries: energyOnly, through: today)
        let finding = try #require(InsightEngine.observations(in: energyOnly, through: today).first)
        #expect(report.summary == isolated.summary)
        #expect(report.summary.contains(String(localized: finding.title)))
        #expect(report.plot?.metric == .energy)
        #expect(report.plot?.points.count == 28)
        #expect(report.plot?.points.first?.day == today.adding(-27))
        #expect(report.plot?.points.last?.day == today)
    }

    @Test func missingAndSparseAnswersDontImplyAStableTrend() {
        let missing = TrendReport(metric: .sleep, entries: [], through: today)
        let entries = [-8, -4, 0].map { makeCheckIn(on: today.adding($0)) }
        let sparse = TrendReport(metric: .sleep, entries: entries, through: today)
        #expect(missing.summary != sparse.summary)
        #expect(sparse.plot?.points.map(\.segment) == [0, 1, 2])
    }

    @MainActor
    @Test func failedReadsStopTheShortcut() {
        let store = CheckInStore { throw CheckInStore.SaveError.unavailable }
        #expect(throws: JournalReadError.self) { try store.reloadForIntent() }
    }

    @MainActor
    @Test func backgroundReadsSeeNewlySyncedData() throws {
        let schema = CheckInStore.schema
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: configuration)
        let store = CheckInStore { container }
        #expect(store[today] == nil)

        let context = ModelContext(container)
        let entry = makeCheckIn(on: today)
        context.insert(try CheckInRecord(entry))
        try context.save()
        try store.reloadForIntent()
        #expect(store[today] == entry)
    }

    @Test func bothReadsAndReturnedEntitiesRequireLocalUnlock() {
        #expect(CheckInStatusIntent.authenticationPolicy == .requiresLocalDeviceAuthentication)
        #expect(GetTrendIntent.authenticationPolicy == .requiresLocalDeviceAuthentication)
        #expect(CheckInStatus.authenticationPolicy == .requiresLocalDeviceAuthentication)
        #expect(TrendReport.authenticationPolicy == .requiresLocalDeviceAuthentication)
    }
}
