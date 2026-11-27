import Foundation
import SwiftData

@Model
public final class CheckInRecord {
    public private(set) var recordID: UUID = UUID()
    private var dayDate: Date = Date.distantPast
    private var mood = 0
    private var energy = 0
    private var irritability = 0
    private var restedness = 0
    private var sleep = 0
    public private(set) var revision = 0

    public init(_ entry: CheckIn) {
        dayDate = entry.day.chartDate
        update(with: entry)
    }

    public var day: TideDay { TideDay(dayDate, in: TideDay.calendar.timeZone) }

    public var entry: CheckIn {
        CheckIn(day: day, mood: mood, energy: energy, irritability: irritability,
                restedness: restedness, sleep: sleep, revision: revision)
    }

    public func update(with entry: CheckIn) {
        precondition(day == entry.day)
        mood = entry.mood
        energy = entry.energy
        irritability = entry.irritability
        restedness = entry.restedness
        sleep = entry.sleep
        revision = entry.revision
    }
}
