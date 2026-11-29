public struct CheckInAnswers: Equatable, Sendable {
    public var mood: Int?
    public var energy: Int?
    public var irritability: Int?
    public var restedness: Int?
    public var sleep: Int?

    public init(mood: Int? = nil, energy: Int? = nil, irritability: Int? = nil,
                restedness: Int? = nil, sleep: Int? = nil) {
        self.mood = mood
        self.energy = energy
        self.irritability = irritability
        self.restedness = restedness
        self.sleep = sleep
    }

    public subscript(metric: Metric) -> Int? {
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

    public var isEmpty: Bool {
        Metric.allCases.allSatisfy { self[$0] == nil }
    }
}
