import Foundation
import TideShared

struct JournalTrendSelection {
    enum Period: String, CaseIterable, Identifiable {
        case month = "30 days", quarter = "90 days", all = "All"
        var id: Self { self }
    }

    var period = Period.month
    var selectedDate: Date?
    var visibleMetrics = Set(Metric.allCases)

    var selectedDay: TideDay? {
        selectedDate.map {
            TideDay($0.addingTimeInterval(12 * 3600), in: TideDay.calendar.timeZone)
        }
    }

    func range(through today: TideDay, earliest: TideDay?) -> ClosedRange<TideDay> {
        let start = switch period {
        case .month: today.adding(-29)
        case .quarter: today.adding(-89)
        case .all: min(earliest ?? today.adding(-29), today.adding(-1))
        }
        return start...today
    }
}
