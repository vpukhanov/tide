import Foundation
import TideShared

enum JournalTrendPeriod: CaseIterable, Identifiable {
    case month, quarter, all

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .month: "30 days"
        case .quarter: "90 days"
        case .all: "All"
        }
    }

    func range(through today: TideDay, earliest: TideDay?) -> ClosedRange<TideDay> {
        let start = switch self {
        case .month: today.adding(-29)
        case .quarter: today.adding(-89)
        case .all: min(earliest ?? today.adding(-29), today.adding(-1))
        }
        return start...today
    }
}
