import Foundation
import TideShared

struct JournalChartDates {
    private static let halfDay: TimeInterval = 12 * 60 * 60

    let days: ClosedRange<TideDay>

    var domain: ClosedRange<Date> {
        days.lowerBound.chartDate.addingTimeInterval(-Self.halfDay)
        ... days.upperBound.chartDate.addingTimeInterval(Self.halfDay)
    }

    func day(at date: Date) -> TideDay {
        let nearest = TideDay(date.addingTimeInterval(Self.halfDay), in: TideDay.calendar.timeZone)
        return min(max(nearest, days.lowerBound), days.upperBound)
    }
}
