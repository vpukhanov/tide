import TideShared

struct TidePresentation {
    enum Sheet: Hashable, Identifiable {
        case editor(TideDay, prefill: CheckInAnswers = CheckInAnswers())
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

    mutating func openCheckIn(on day: TideDay, prefill: CheckInAnswers = CheckInAnswers()) {
        guard sheet == nil else { return }
        sheet = day > today ? .readOnlyCheckIn(day) : .editor(day, prefill: prefill)
    }

    /// Coalesce repeated requests. A different prefill must never replace an active draft.
    mutating func openRequestedCheckIn(_ request: CheckInRoute.Request = .today, storeAvailable: Bool) -> Bool {
        guard storeAvailable else { return false }
        let (day, answers) = switch request {
        case .today: (today, CheckInAnswers())
        case .day(let day, let answers): (day, answers)
        }
        if let sheet {
            switch sheet {
            case .editor(let openDay, let prefill):
                return openDay == day && (answers.isEmpty || prefill == answers)
            case .readOnlyCheckIn(let openDay):
                return openDay == day && day > today
            case .historyMonth, .settings: return false
            }
        }
        openCheckIn(on: day, prefill: answers)
        return true
    }
}
