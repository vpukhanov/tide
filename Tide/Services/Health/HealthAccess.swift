import Foundation
import HealthKit
import TideShared

@MainActor
protocol SleepHealthAccess {
    func sleepAccessRequestStatus() async throws -> HKAuthorizationRequestStatus
    func sleepMinutes(for day: TideDay) async throws -> Int?
}

@MainActor
protocol CheckInHealthAccess: SleepHealthAccess {
    var isAvailable: Bool { get }
    func requestSleepAccess() async throws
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
    private var moodUpdates: [TideDay: (revision: Int, task: Task<Void, Error>)] = [:]

    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    func sleepAccessRequestStatus() async throws -> HKAuthorizationRequestStatus {
        guard isAvailable else { throw AccessError.unavailable }
        return try await store.statusForAuthorizationRequest(toShare: [], read: [sleepType])
    }

    func requestSleepAccess() async throws {
        guard isAvailable else { throw AccessError.unavailable }
        try await store.requestAuthorization(toShare: [], read: [sleepType])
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
        // A stale write could restore a mood after it was cleared.
        let previous = moodUpdates[entry.day]
        if let previous, previous.revision > entry.revision { return }
        let update = Task {
            _ = await previous?.task.result
            try await updateMood(for: entry)
        }
        moodUpdates[entry.day] = (entry.revision, update)
        try await update.value
    }

    private func updateMood(for entry: CheckIn) async throws {
        guard isAvailable else { throw AccessError.unavailable }
        guard store.authorizationStatus(for: moodType) == .sharingAuthorized else {
            throw AccessError.moodSharingDenied
        }
        let identifier = "tide-daily-mood-\(entry.day.key)"
        guard let mood = entry.mood else {
            let predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [
                HKQuery.predicateForObjects(from: HKSource.default()),
                HKQuery.predicateForObjects(withMetadataKey: HKMetadataKeySyncIdentifier, allowedValues: [identifier]),
                HKQuery.predicateForObjects(withMetadataKey: HKMetadataKeySyncVersion,
                                            operatorType: .lessThan, value: NSNumber(value: entry.revision))
            ])
            _ = try await store.deleteObjects(of: moodType, predicate: predicate)
            return
        }
        let date = min(.now, entry.day.date(hour: 12))
        let sample = HKStateOfMind(date: date, kind: .dailyMood, valence: Double(mood - 3) * 0.5,
                                   labels: [], associations: [], metadata: [
            HKMetadataKeySyncIdentifier: identifier,
            HKMetadataKeySyncVersion: entry.revision
        ])
        try await store.save(sample)
    }
}
