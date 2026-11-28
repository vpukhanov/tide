import Foundation
import HealthKit
import TideShared

@MainActor
protocol SleepHealthAccess {
    func sleepAccessRequestStatus() async throws -> HKAuthorizationRequestStatus
    func requestSleepAccess() async throws
    func hasReadableSleepSample() async throws -> Bool
    func hasLimitedSleepReadAccess() async throws -> Bool
    func sleepMinutes(for day: TideDay) async throws -> Int?
}

@MainActor
protocol CheckInHealthAccess: SleepHealthAccess {
    var isAvailable: Bool { get }
    func requestMoodAccess() async throws
    func shareMood(_ entry: CheckIn) async throws
}

@MainActor
final class HealthAccess: CheckInHealthAccess {
    enum AccessError: Error {
        case unavailable, moodSharingDenied
    }

    private let store = HKHealthStore()
    private let sleepType = HKCategoryType(.sleepAnalysis)
    private let moodType = HKObjectType.stateOfMindType()

    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    func sleepAccessRequestStatus() async throws -> HKAuthorizationRequestStatus {
        guard isAvailable else { throw AccessError.unavailable }
        return try await store.statusForAuthorizationRequest(toShare: [], read: [sleepType])
    }

    func requestSleepAccess() async throws {
        guard isAvailable else { throw AccessError.unavailable }
        try await store.requestAuthorization(toShare: [], read: [sleepType])
    }

    func hasReadableSleepSample() async throws -> Bool {
        let predicate = HKSamplePredicate.categorySample(type: sleepType)
        let query = HKSampleQueryDescriptor(predicates: [predicate], sortDescriptors: [], limit: 1)
        return try await !query.result(for: store).isEmpty
    }

    func hasLimitedSleepReadAccess() async throws -> Bool {
        let authorizationDates = try await store.earliestAuthorizedSampleDate(for: [sleepType])
        return authorizationDates[sleepType] != nil
    }

    func requestMoodAccess() async throws {
        guard isAvailable else { throw AccessError.unavailable }
        try await store.requestAuthorization(toShare: [moodType], read: [])
        guard store.authorizationStatus(for: moodType) == .sharingAuthorized else {
            throw AccessError.moodSharingDenied
        }
    }

    func sleepMinutes(for day: TideDay) async throws -> Int? {
        guard isAvailable else { throw AccessError.unavailable }
        let timeZone = TimeZone.current
        let start = day.date(in: timeZone)
        let end = min(.now, day.adding(1).date(in: timeZone))
        guard end > start else { return nil }

        let window = HKQuery.predicateForSamples(withStart: day.adding(-1).date(in: timeZone),
                                                  end: end, options: [.strictEndDate])
        let asleep = HKCategoryValueSleepAnalysis.allAsleepValues
        let predicate = HKSamplePredicate.categorySample(type: sleepType, predicate: window)
        let query = HKSampleQueryDescriptor(predicates: [predicate],
                                            sortDescriptors: [SortDescriptor(\HKCategorySample.startDate)])
        let samples = try await query.result(for: store)
        let intervals = samples.compactMap { sample -> DateInterval? in
            guard let value = HKCategoryValueSleepAnalysis(rawValue: sample.value),
                  asleep.contains(value), sample.startDate < sample.endDate else { return nil }
            return DateInterval(start: sample.startDate, end: sample.endDate)
        }
        return SleepSession.mainDuration(in: intervals, wakingBetween: start..<end)
    }

    func shareMood(_ entry: CheckIn) async throws {
        guard isAvailable else { throw AccessError.unavailable }
        guard store.authorizationStatus(for: moodType) == .sharingAuthorized else {
            throw AccessError.moodSharingDenied
        }
        let date = min(.now, entry.day.date(hour: 12))
        let mood = HKStateOfMind(date: date, kind: .dailyMood, valence: Double(entry.mood - 3) * 0.5,
                                 labels: [], associations: [], metadata: [
            HKMetadataKeySyncIdentifier: "tide-daily-mood-\(entry.day.key)",
            HKMetadataKeySyncVersion: entry.revision
        ])
        try await store.save(mood)
    }
}
