import Foundation
import TideShared

struct CheckInHistoryMonth {
    struct Row: Identifiable {
        let day: TideDay
        let entry: CheckIn?
        let isReadOnly: Bool
        var id: TideDay { day }
    }

    let displayedMonth: TideDay
    let previousMonth: TideDay?
    let nextMonth: TideDay?
    let monthsWithEntries: [TideDay]
    let rows: [Row]
    private let currentMonth: TideDay

    var isCurrentMonth: Bool { displayedMonth == currentMonth }

    /// Entries are unique by day and ordered from oldest to newest.
    init(entries: [CheckIn], today: TideDay, anchor: TideDay?) {
        let calendar = TideDay.calendar
        func day(_ date: Date) -> TideDay { TideDay(date, in: calendar.timeZone) }
        func month(containing day: TideDay) -> DateInterval {
            calendar.dateInterval(of: .month, for: day.chartDate)!
        }

        let first = entries.first?.day
        let last = entries.last?.day
        let oldest = month(containing: min(first ?? today, today)).start
        let newest = month(containing: max(last ?? today, today)).start
        let requested = month(containing: anchor ?? today).start
        let displayed = min(max(requested, oldest), newest)

        currentMonth = day(month(containing: today).start)
        displayedMonth = day(displayed)
        previousMonth = displayed > oldest ? calendar.date(byAdding: .month, value: -1, to: displayed).map(day) : nil
        nextMonth = displayed < newest ? calendar.date(byAdding: .month, value: 1, to: displayed).map(day) : nil
        monthsWithEntries = Set(entries.map { day(month(containing: $0.day).start) }).sorted(by: >)

        guard let first, let last else {
            rows = []
            return
        }
        let interval = month(containing: displayedMonth)
        let start = max(first, day(interval.start))
        let end = min(max(today, last), day(interval.end).adding(-1))
        guard start <= end else {
            rows = []
            return
        }

        let monthEntries = entries.lazy.drop { $0.day < start }.prefix { $0.day <= end }
        let entriesByDay = Dictionary(uniqueKeysWithValues: monthEntries.map { ($0.day, $0) })
        rows = (0...start.distance(to: end)).compactMap { offset in
            let rowDay = end.adding(-offset)
            let entry = entriesByDay[rowDay]
            guard rowDay < today || entry != nil else { return nil }
            return Row(day: rowDay, entry: entry, isReadOnly: rowDay > today)
        }
    }

    func anchor(for destination: TideDay) -> TideDay? {
        destination == currentMonth ? nil : destination
    }
}

extension TideDay {
    var startOfMonth: Self {
        let calendar = Self.calendar
        guard let start = calendar.dateInterval(of: .month, for: chartDate)?.start else { return self }
        return Self(start, in: calendar.timeZone)
    }
}
