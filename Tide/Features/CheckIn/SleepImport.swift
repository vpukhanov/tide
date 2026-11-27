import HealthKit
import Observation
import SwiftUI
import TideShared

@MainActor
@Observable
final class SleepImport {
    enum Feedback {
        case imported, noSleep, failed
    }

    private let day: TideDay
    private let health: any SleepHealthAccess
    private var didCheckSleepAccess = false

    private(set) var canRequestSleepAccess = false
    private(set) var requestingSleepAccess = false
    private(set) var feedback: Feedback?

    init(day: TideDay, health: any SleepHealthAccess) {
        self.day = day
        self.health = health
    }

    func prepare(automaticallyImport: Binding<Bool>, newEntrySleep: Binding<Int?>?) async {
        guard !didCheckSleepAccess,
              let status = try? await health.sleepAccessRequestStatus(),
              !Task.isCancelled else { return }
        canRequestSleepAccess = status == .shouldRequest
        if status == .unnecessary, automaticallyImport.wrappedValue {
            try? await fillSleep(newEntrySleep)
        }
        if !Task.isCancelled { didCheckSleepAccess = true }
    }

    func request(automaticallyImport: Binding<Bool>, newEntrySleep: Binding<Int?>?) async {
        guard canRequestSleepAccess, !requestingSleepAccess else { return }
        requestingSleepAccess = true
        feedback = nil
        defer { requestingSleepAccess = false }
        do {
            try await health.requestSleepAccess()
            canRequestSleepAccess = false
            guard try await canConfirmReadAccess() else { return }
            automaticallyImport.wrappedValue = true
            try await fillSleep(newEntrySleep, reportMissingSleep: true)
        } catch {
            feedback = .failed
        }
    }

    func clearFeedback() {
        feedback = nil
    }

    private func canConfirmReadAccess() async throws -> Bool {
        // Full access to an empty store and denied access can look identical.
        if try await health.hasReadableSleepSample() { return true }
        return try await health.hasLimitedSleepReadAccess()
    }

    private func fillSleep(_ sleep: Binding<Int?>?, reportMissingSleep: Bool = false) async throws {
        guard let sleep, sleep.wrappedValue == nil else { return }
        let duration = try await health.sleepMinutes(for: day)
        guard !Task.isCancelled, sleep.wrappedValue == nil else { return }
        if let duration {
            sleep.wrappedValue = duration
            feedback = .imported
        } else if reportMissingSleep {
            feedback = .noSleep
        }
    }
}
