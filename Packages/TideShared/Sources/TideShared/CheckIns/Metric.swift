public enum Metric: String, CaseIterable, Identifiable, Sendable {
    case mood, energy, irritability, restedness, sleep

    public var id: Self { self }

    public var title: String {
        switch self {
        case .mood: "Mood"
        case .energy: "Energy"
        case .irritability: "Irritability"
        case .restedness: "Restedness"
        case .sleep: "Sleep"
        }
    }

    public var question: String {
        switch self {
        case .mood: "How pleasant was your day overall?"
        case .energy: "How much energy did you have?"
        case .irritability: "How irritable did you feel?"
        case .restedness: "How rested did you feel on waking?"
        case .sleep: "How long did you sleep before waking?"
        }
    }

    public var levels: [String] {
        switch self {
        case .mood: ["Very unpleasant", "Unpleasant", "Neutral", "Pleasant", "Very pleasant"]
        case .energy: ["Exhausted", "Low", "Moderate", "Energetic", "Very energetic"]
        case .irritability: ["None", "Mild", "Moderate", "Strong", "Extreme"]
        case .restedness: ["Not at all", "A little", "Mostly", "Completely"]
        case .sleep: []
        }
    }

    public var unitChange: Double { self == .sleep ? 60 : 1 }

    public func display(_ value: Double) -> String {
        if self == .sleep {
            return Self.duration(Int(value.rounded()))
        }
        let lower = Int(value.rounded(.down)) - 1
        let upper = Int(value.rounded(.up)) - 1
        guard levels.indices.contains(lower), levels.indices.contains(upper) else { return "—" }
        if lower == upper { return levels[lower] }
        return "Between \(levels[lower].lowercased()) and \(levels[upper].lowercased())"
    }

    public static func duration(_ minutes: Int) -> String {
        let hours = minutes / 60
        let remainder = minutes % 60
        if hours == 0 { return "\(remainder) min" }
        if remainder == 0 { return "\(hours) hr" }
        return "\(hours) hr \(remainder) min"
    }
}
