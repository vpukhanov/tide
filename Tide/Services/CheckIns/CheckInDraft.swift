import TideShared

struct CheckInDraft: Equatable {
    var mood: Int?
    var energy: Int?
    var irritability: Int?
    var restedness: Int?
    var sleep: Int?

    init(_ entry: CheckIn?) {
        mood = entry?.mood
        energy = entry?.energy
        irritability = entry?.irritability
        restedness = entry?.restedness
        sleep = entry?.sleep
    }

    subscript(metric: Metric) -> Int? {
        get {
            switch metric {
            case .mood: mood
            case .energy: energy
            case .irritability: irritability
            case .restedness: restedness
            case .sleep: sleep
            }
        }
        set {
            switch metric {
            case .mood: mood = newValue
            case .energy: energy = newValue
            case .irritability: irritability = newValue
            case .restedness: restedness = newValue
            case .sleep: sleep = newValue
            }
        }
    }

    var remaining: Int { Metric.allCases.count { self[$0] == nil } }

    func entry(for day: TideDay, revision: Int) -> CheckIn? {
        guard let mood, Metric.mood.validValues.contains(mood),
              let energy, Metric.energy.validValues.contains(energy),
              let irritability, Metric.irritability.validValues.contains(irritability),
              let restedness, Metric.restedness.validValues.contains(restedness),
              let sleep, Metric.sleep.validValues.contains(sleep) else { return nil }
        return CheckIn(day: day, mood: mood, energy: energy, irritability: irritability,
                       restedness: restedness, sleep: sleep, revision: revision)
    }
}
