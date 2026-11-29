import Foundation
import SwiftData

@Model
public final class DeletedCheckIn {
    private var dayDate: Date = Date.distantPast
    public private(set) var revision = 0

    public init(day: TideDay, revision: Int) {
        dayDate = day.chartDate
        self.revision = revision
    }

    public var day: TideDay { TideDay(dayDate, in: TideDay.calendar.timeZone) }
}
