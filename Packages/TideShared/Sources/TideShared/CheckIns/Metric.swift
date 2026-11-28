import Foundation

public enum Metric: String, CaseIterable, Identifiable, Sendable {
    case mood, energy, irritability, restedness, sleep

    public var id: Self { self }

    public var title: String {
        switch self {
        case .mood: String(localized: "Mood", bundle: .module)
        case .energy: String(localized: "Energy", bundle: .module)
        case .irritability: String(localized: "Irritability", bundle: .module)
        case .restedness: String(localized: "Restedness", bundle: .module)
        case .sleep: String(localized: "Sleep", bundle: .module)
        }
    }

    public var question: String {
        switch self {
        case .mood: String(localized: "How pleasant was your day overall?", bundle: .module)
        case .energy: String(localized: "How much energy did you have?", bundle: .module)
        case .irritability: String(localized: "How irritable did you feel?", bundle: .module)
        case .restedness: String(localized: "How rested did you feel on waking?", bundle: .module)
        case .sleep: String(localized: "How long did you sleep before waking?", bundle: .module)
        }
    }

    public var levels: [String] {
        switch self {
        case .mood: [
            String(localized: "Very unpleasant", bundle: .module),
            String(localized: "Unpleasant", bundle: .module),
            String(localized: "Neutral", bundle: .module),
            String(localized: "Pleasant", bundle: .module),
            String(localized: "Very pleasant", bundle: .module),
        ]
        case .energy: [
            String(localized: "Exhausted", bundle: .module),
            String(localized: "Low", bundle: .module),
            String(localized: "Moderate", bundle: .module),
            String(localized: "Energetic", bundle: .module),
            String(localized: "Very energetic", bundle: .module),
        ]
        case .irritability: [
            String(localized: "None", bundle: .module),
            String(localized: "Mild", bundle: .module),
            String(localized: "Moderate", bundle: .module),
            String(localized: "Strong", bundle: .module),
            String(localized: "Extreme", bundle: .module),
        ]
        case .restedness: [
            String(localized: "Not at all", bundle: .module),
            String(localized: "A little", bundle: .module),
            String(localized: "Mostly", bundle: .module),
            String(localized: "Completely", bundle: .module),
        ]
        case .sleep: []
        }
    }

    public var unitChange: Double { self == .sleep ? 60 : 1 }

    public var validValues: ClosedRange<Int> {
        self == .sleep ? 0...(24 * 60) : 1...levels.count
    }

    public func display(_ value: Double) -> String {
        if self == .sleep {
            return Self.duration(Int(value.rounded()))
        }
        let lower = Int(value.rounded(.down)) - 1
        let upper = Int(value.rounded(.up)) - 1
        let levels = self.levels
        guard levels.indices.contains(lower), levels.indices.contains(upper) else { return "—" }
        if lower == upper { return levels[lower] }
        return String(localized: "Between \(levels[lower].lowercased()) and \(levels[upper].lowercased())", bundle: .module)
    }

    public static func duration(_ minutes: Int) -> String {
        let hours = minutes / 60
        let remainder = minutes % 60
        if hours == 0 { return String(localized: "\(remainder) min", bundle: .module) }
        if remainder == 0 { return String(localized: "\(hours) hr", bundle: .module) }
        return String(localized: "\(hours) hr \(remainder) min", bundle: .module)
    }
}
