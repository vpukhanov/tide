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

    @Test func sampleHealthSimulatesPermissionAndOnlyReturnsFixtureSleep() async throws {
        let health = SampleHealthAccess(sleepImportEnabled: false)
        let day = TideDay(utcDate(2026, 6, 15), in: .gmt)

        #expect(try await health.sleepAccessRequestStatus() == .shouldRequest)
        #expect(try await health.sleepMinutes(for: day) == nil)

        try await health.requestSleepAccess()
        #expect(try await health.sleepAccessRequestStatus() == .unnecessary)
        #expect(try await health.sleepMinutes(for: day) == 420)

        try await health.requestMoodAccess()
        try await health.shareMood(makeCheckIn(on: day))
    }

    @Test func sampleHealthRespectsAnEnabledImportPreferenceOnLaunch() async throws {
        let health = SampleHealthAccess(sleepImportEnabled: true)
        let day = TideDay(utcDate(2026, 6, 15), in: .gmt)

        #expect(try await health.sleepAccessRequestStatus() == .unnecessary)
        #expect(try await health.sleepMinutes(for: day) == 420)
    }
}
#endif
