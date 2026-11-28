import HealthKit
import SwiftUI
import TideShared

@MainActor
final class SleepImport {
    private let day: TideDay
    private let health: any SleepHealthAccess
    private var didAttemptImport = false

    init(day: TideDay, health: any SleepHealthAccess) {
        self.day = day
        self.health = health
    }

    func importIfNeeded(automaticallyImport: Bool, newEntrySleep: Binding<Int?>?) async {
        guard automaticallyImport, !didAttemptImport,
              let sleep = newEntrySleep, sleep.wrappedValue == nil, !Task.isCancelled,
              let status = try? await health.sleepAccessRequestStatus(),
              !Task.isCancelled else { return }

        if status == .unnecessary, sleep.wrappedValue == nil,
           let duration = try? await health.sleepMinutes(for: day),
           !Task.isCancelled, sleep.wrappedValue == nil {
            sleep.wrappedValue = duration
        }
        if !Task.isCancelled { didAttemptImport = true }
    }
}
