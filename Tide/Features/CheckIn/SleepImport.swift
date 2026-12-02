import HealthKit
import TideShared

@MainActor
final class SleepImport {
    private let day: TideDay
    private let health: any SleepHealthAccess
    private var didAttemptImport = false
    private var latestAttempt = 0

    init(day: TideDay, health: any SleepHealthAccess) {
        self.day = day
        self.health = health
    }

    func importIfNeeded(whileEligible isEligible: () -> Bool) async -> Int? {
        guard !didAttemptImport, !Task.isCancelled, isEligible() else { return nil }
        latestAttempt += 1
        let attempt = latestAttempt

        guard let status = try? await health.sleepAccessRequestStatus(),
              attempt == latestAttempt, !Task.isCancelled, isEligible() else { return nil }
        guard status == .unnecessary else {
            didAttemptImport = true
            return nil
        }
        let duration = try? await health.sleepMinutes(for: day)
        guard attempt == latestAttempt, !Task.isCancelled, isEligible() else { return nil }
        didAttemptImport = true
        return duration
    }
}
