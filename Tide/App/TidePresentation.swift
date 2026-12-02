import TideShared

struct TidePresentation {
    enum Sheet: Hashable, Identifiable {
        case editor(TideDay)
        case readOnlyCheckIn(TideDay)
        case historyMonth
        case settings

        var id: Self { self }
    }

    private(set) var today: TideDay
    var sheet: Sheet?
    var highlightedInsightID: TideInsight.ID?

    init(today: TideDay) {
        self.today = today
    }

    mutating func updateDay(_ day: TideDay) {
        guard day != today else { return }
        today = day
        highlightedInsightID = nil
    }

    mutating func openCheckIn(on day: TideDay) {
        guard sheet == nil else { return }
        sheet = day > today ? .readOnlyCheckIn(day) : .editor(day)
    }

    /// Returns true once the pending request has a matching editor.
    mutating func openRequestedCheckIn(storeAvailable: Bool) -> Bool {
        guard storeAvailable else { return false }
        openCheckIn(on: today)
        return sheet == .editor(today)
    }
}
