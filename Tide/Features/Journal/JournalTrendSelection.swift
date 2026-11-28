import Foundation
import TideShared

struct JournalTrendSelection {
    enum Period: CaseIterable, Identifiable {
        case month, quarter, all
        var id: Self { self }

        var title: LocalizedStringResource {
            switch self {
            case .month: "30 days"
            case .quarter: "90 days"
            case .all: "All"
            }
        }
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

