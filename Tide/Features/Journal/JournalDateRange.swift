import Foundation
import TideShared

extension ClosedRange<TideDay> {
    func dateRangeLabel(locale: Locale) -> String {
        let calendar = TideDay.calendar
        let style = Date.IntervalFormatStyle(date: .abbreviated, time: .omitted, locale: locale,
                                             calendar: calendar, timeZone: calendar.timeZone)
        return style.format(lowerBound.chartDate..<upperBound.chartDate)
    }
}
