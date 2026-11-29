import HealthKit
import TideShared

@MainActor
final class SleepImport {
    private let day: TideDay
    private let health: any SleepHealthAccess
    private var didAttemptImport = false
    private var isImporting = false

    init(day: TideDay, health: any SleepHealthAccess) {
        self.day = day
        self.health = health
    }

    func importIfNeeded(whileEligible isEligible: () -> Bool) async -> Int? {
        guard !didAttemptImport, !isImporting, !Task.isCancelled, isEligible() else { return nil }
        isImporting = true
        defer { isImporting = false }

        guard let status = try? await health.sleepAccessRequestStatus(), !Task.isCancelled else { return nil }
        guard status == .unnecessary, isEligible() else {
            didAttemptImport = true
            return nil
        }
        let duration = try? await health.sleepMinutes(for: day)
        guard !Task.isCancelled else { return nil }
        didAttemptImport = true
        return isEligible() ? duration : nil
    }
}
