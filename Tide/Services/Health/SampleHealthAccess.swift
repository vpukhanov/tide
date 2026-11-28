#if DEBUG
import HealthKit
import TideShared

@MainActor
final class SampleHealthAccess: CheckInHealthAccess {
    let isAvailable = true
    private var sleepAccessGranted: Bool

    init(sleepImportEnabled: Bool) {
        sleepAccessGranted = sleepImportEnabled
    }

    func sleepAccessRequestStatus() async throws -> HKAuthorizationRequestStatus {
        sleepAccessGranted ? .unnecessary : .shouldRequest
    }

    func requestSleepAccess() async throws { sleepAccessGranted = true }
    func hasReadableSleepSample() async throws -> Bool { sleepAccessGranted }
    func hasLimitedSleepReadAccess() async throws -> Bool { false }
    func sleepMinutes(for day: TideDay) async throws -> Int? { sleepAccessGranted ? 420 : nil }
    func requestMoodAccess() async throws {}
    func shareMood(_ entry: CheckIn) async throws {}
}
#endif
