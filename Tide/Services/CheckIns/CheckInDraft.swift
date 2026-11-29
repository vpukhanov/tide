import TideShared

struct CheckInDraft: Equatable {
    var answers: CheckInAnswers

    init(_ entry: CheckIn?) {
        answers = entry?.answers ?? CheckInAnswers()
    }

    subscript(metric: Metric) -> Int? {
        get { answers[metric] }
        set { answers[metric] = newValue }
    }

    var answeredCount: Int { Metric.allCases.count { self[$0] != nil } }

    var canSave: Bool {
        answeredCount > 0 && Metric.allCases.allSatisfy { metric in
            guard let value = self[metric] else { return true }
            return metric.validValues.contains(value)
        }
    }

    func entry(for day: TideDay, revision: Int) -> CheckIn? {
        guard canSave else { return nil }
        return CheckIn(day: day, answers: answers, revision: revision)
    }
}
