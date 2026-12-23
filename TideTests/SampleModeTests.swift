#if DEBUG
import Foundation
import Testing
import TideShared
@testable import Tide

@MainActor
struct SampleModeTests {
    @Test func samplePreferencesUseASeparateDomain() {
        let key = "sample-test-\(UUID().uuidString)"
        let sample = SampleCheckIns.preferences
        defer { sample.removeObject(forKey: key) }

        sample.set(true, forKey: key)

        #expect(sample.bool(forKey: key))
        #expect(UserDefaults.standard.object(forKey: key) == nil)
    }

    @Test func sampleHealthReturnsSleepAfterSimulatedPermission() async throws {
        let health = SampleHealthAccess(sleepImportEnabled: false)
        let day = TideDay(utcDate(2026, 6, 15), in: .gmt)

        #expect(try await health.sleepAccessRequestStatus() == .shouldRequest)
        #expect(try await health.sleepMinutes(for: day) == nil)

        try await health.requestSleepAccess()
        #expect(try await health.sleepAccessRequestStatus() == .unnecessary)
        #expect(try await health.sleepMinutes(for: day) == 420)
    }

    @Test func sampleHealthRespectsAnEnabledImportPreferenceOnLaunch() async throws {
        let health = SampleHealthAccess(sleepImportEnabled: true)
        let day = TideDay(utcDate(2026, 6, 15), in: .gmt)

        #expect(try await health.sleepAccessRequestStatus() == .unnecessary)
        #expect(try await health.sleepMinutes(for: day) == 420)
    }

    @Test func ordinarySampleJournalStaysQuiet() {
        let today = TideDay.today
        let entries = (0...99).compactMap { daysAgo -> CheckIn? in
            daysAgo == 2 ? nil : SampleCheckIns.entry(daysAgo: daysAgo, today: today, noteStretch: false)
        }.sorted { $0.day < $1.day }
        #expect(JournalNoteEngine.currentNote(in: entries, through: today) == nil)
        #expect(entries.first { $0.day == today }?.mood == 4)
        #expect(entries.first { $0.day == today.adding(-1) }?.mood == 5)
    }

    @Test func noteSampleJournalShowsShorterSleepWhileRested() throws {
        let today = TideDay.today
        let entries = (0...99).compactMap { daysAgo -> CheckIn? in
            daysAgo == 2 ? nil : SampleCheckIns.entry(daysAgo: daysAgo, today: today, noteStretch: true)
        }.sorted { $0.day < $1.day }
        let note = try #require(JournalNoteEngine.currentNote(in: entries, through: today))
        #expect(note.kind == .shorterSleepStillRested)
        #expect(note.earlierMatchCount >= 1)
    }

    @Test func screenshotFixtureAddsMedicationChanges() {
        let start = SampleCheckIns.medications(daysAgo: 16, screenshot: true)
        let change = SampleCheckIns.medications(daysAgo: 7, screenshot: true)
        #expect(start?.map(\.name) == ["Vitamin D", "Magnesium"])
        #expect(change?.last?.amount == 100)
        #expect(SampleCheckIns.medications(daysAgo: 0, screenshot: true) == nil)
        #expect(SampleCheckIns.medications(daysAgo: 7, screenshot: false) == nil)
    }
}
#endif
