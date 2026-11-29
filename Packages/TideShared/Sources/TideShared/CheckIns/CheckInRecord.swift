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
    public private(set) var revision = 0
    public private(set) var deletionRevision = 0

    public init(_ entry: CheckIn, deletionRevision: Int = 0) {
        dayDate = entry.day.chartDate
        self.deletionRevision = deletionRevision
        update(with: entry)
    }

    public var day: TideDay { TideDay(dayDate, in: TideDay.calendar.timeZone) }

    public var entry: CheckIn {
        CheckIn(day: day, mood: answer(mood), energy: answer(energy), irritability: answer(irritability),
                restedness: answer(restedness), sleep: answer(sleep), revision: revision)
    }

    public func update(with entry: CheckIn) {
        precondition(day == entry.day)
        mood = entry.mood ?? Self.unansweredValue
        energy = entry.energy ?? Self.unansweredValue
        irritability = entry.irritability ?? Self.unansweredValue
        restedness = entry.restedness ?? Self.unansweredValue
        sleep = entry.sleep ?? Self.unansweredValue
        revision = entry.revision
    }

    private func answer(_ value: Int) -> Int? {
        value == Self.unansweredValue ? nil : value
    }
}
