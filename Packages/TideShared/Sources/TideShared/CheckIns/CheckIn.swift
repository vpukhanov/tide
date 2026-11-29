public struct CheckIn: Equatable, Sendable {
    public let day: TideDay
    public let answers: CheckInAnswers
    /// A new list effective on this day. An empty list records no daily medications.
    public let medications: [Medication]?
    public let revision: Int

    public var mood: Int? { answers.mood }
    public var energy: Int? { answers.energy }
    public var irritability: Int? { answers.irritability }
    public var restedness: Int? { answers.restedness }
    public var sleep: Int? { answers.sleep }

    public init(day: TideDay, mood: Int? = nil, energy: Int? = nil, irritability: Int? = nil,
                restedness: Int? = nil, sleep: Int? = nil, medications: [Medication]? = nil, revision: Int) {
        self.init(day: day, answers: CheckInAnswers(mood: mood, energy: energy, irritability: irritability,
                                                   restedness: restedness, sleep: sleep),
                  medications: medications, revision: revision)
    }

    public init(day: TideDay, answers: CheckInAnswers, medications: [Medication]? = nil, revision: Int) {
        self.day = day
        self.answers = answers
        self.medications = medications
        self.revision = revision
    }

    public subscript(metric: Metric) -> Int? { answers[metric] }
}
