import Observation
import TideShared

@Observable
@MainActor
final class JournalDaySelection {
    private(set) var selectedDay: TideDay?
    private(set) var historyMonth: TideDay?

    init(selectedDay: TideDay? = nil) {
        self.selectedDay = selectedDay
        historyMonth = selectedDay?.startOfMonth
    }

    func select(_ day: TideDay?) {
        guard day != selectedDay else { return }
        selectedDay = day
        if let day { browseHistory(month: day) }
    }

    func browseHistory(month day: TideDay?) {
        let month = day?.startOfMonth
        if historyMonth != month { historyMonth = month }
    }
}
