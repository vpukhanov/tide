import Observation
import TideShared

@Observable
final class JournalDaySelection {
    private(set) var selectedDay: TideDay?
    var historyMonth: TideDay?

    init(selectedDay: TideDay? = nil) {
        self.selectedDay = selectedDay
        historyMonth = selectedDay
    }

    func select(_ day: TideDay?) {
        guard day != selectedDay else { return }
        selectedDay = day
        if let day, historyMonth != day { historyMonth = day }
    }
}
