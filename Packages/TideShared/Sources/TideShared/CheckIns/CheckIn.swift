public struct CheckIn: Identifiable, Equatable, Sendable {
    public let day: TideDay
    public let mood: Int?
    public let energy: Int?
    public let irritability: Int?
    public let restedness: Int?
    public let sleep: Int?
    public let revision: Int

    public init(day: TideDay, mood: Int? = nil, energy: Int? = nil, irritability: Int? = nil,
                restedness: Int? = nil, sleep: Int? = nil, revision: Int) {
        self.day = day
        self.mood = mood
        self.energy = energy
        self.irritability = irritability
        self.restedness = restedness
        self.sleep = sleep
        self.revision = revision
    }

    public var id: TideDay { day }

    public subscript(metric: Metric) -> Int? {
        switch metric {
        case .mood: mood
        case .energy: energy
        case .irritability: irritability
        case .restedness: restedness
        case .sleep: sleep
        }
    }
}
