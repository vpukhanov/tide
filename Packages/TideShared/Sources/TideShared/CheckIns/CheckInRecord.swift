import Foundation
import SwiftData

@Model
public final class CheckInRecord {
    // Preserve the existing SwiftData and CloudKit integer fields. Every metric has a nonnegative scale.
    private static let unansweredValue = -1

    public private(set) var recordID: UUID = UUID()
    private var dayDate: Date = Date.distantPast
    private var mood = 0
    private var energy = 0
    private var irritability = 0
    private var restedness = 0
    private var sleep = 0
    private var medicationData: Data?
    public private(set) var revision = 0
    public private(set) var deletionRevision = 0

    public init(_ entry: CheckIn, deletionRevision: Int = 0) throws {
        dayDate = entry.day.chartDate
        self.deletionRevision = deletionRevision
        try update(with: entry)
    }

    public var day: TideDay { TideDay(dayDate, in: TideDay.calendar.timeZone) }

    public var entry: CheckIn {
        CheckIn(day: day, mood: answer(mood), energy: answer(energy), irritability: answer(irritability),
                restedness: answer(restedness), sleep: answer(sleep), medications: medications, revision: revision)
    }

    public func update(with entry: CheckIn) throws {
        precondition(day == entry.day)
        if medications != entry.medications {
            medicationData = try entry.medications.map { try JSONEncoder().encode($0) }
        }
        mood = entry.mood ?? Self.unansweredValue
        energy = entry.energy ?? Self.unansweredValue
        irritability = entry.irritability ?? Self.unansweredValue
        restedness = entry.restedness ?? Self.unansweredValue
        sleep = entry.sleep ?? Self.unansweredValue
        revision = entry.revision
    }

    private var medications: [Medication]? {
        medicationData.flatMap { try? JSONDecoder().decode([Medication].self, from: $0) }
    }

    private func answer(_ value: Int) -> Int? {
        value == Self.unansweredValue ? nil : value
    }
}
