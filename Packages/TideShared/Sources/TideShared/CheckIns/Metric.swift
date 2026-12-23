import Foundation

public enum Metric: String, CaseIterable, Identifiable, Sendable {
    case mood, energy, irritability, restedness, sleep

    public var id: Self { self }

    public var title: String { title(locale: .current) }

    public func title(locale: Locale) -> String {
        switch self {
        case .mood: localized("Mood", locale: locale)
        case .energy: localized("Energy", locale: locale)
        case .irritability: localized("Irritability", locale: locale)
        case .restedness: localized("Restedness", locale: locale)
        case .sleep: localized("Sleep", locale: locale)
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

    public var levels: [String] { levels(locale: .current) }

    public func levels(locale: Locale) -> [String] {
        switch self {
        case .mood: [
            localized("Very unpleasant", locale: locale),
            localized("Unpleasant", locale: locale),
            localized("Neutral", locale: locale),
            localized("Pleasant", locale: locale),
            localized("Very pleasant", locale: locale),
        ]
        case .energy: [
            localized("Exhausted", locale: locale),
            localized("Low", locale: locale),
            localized("Moderate", locale: locale),
            localized("Energetic", locale: locale),
            localized("Very energetic", locale: locale),
        ]
        case .irritability: [
            localized("None", locale: locale),
            localized("Mild", locale: locale),
            localized("Moderate", locale: locale),
            localized("Strong", locale: locale),
            localized("Extreme", locale: locale),
        ]
        case .restedness: [
            localized("Not at all", locale: locale),
            localized("A little", locale: locale),
            localized("Mostly", locale: locale),
            localized("Completely", locale: locale),
        ]
        case .sleep: []
        }
    }

    public var unitChange: Double { self == .sleep ? 60 : 1 }

    public var validValues: ClosedRange<Int> {
        switch self {
        case .mood, .energy, .irritability: 1...5
        case .restedness: 1...4
        case .sleep: 0...(24 * 60)
        }
    }

    public func display(_ value: Int) -> String {
        display(value, locale: .current)
    }

    public func display(_ value: Int, locale: Locale) -> String {
        if self == .sleep { return Self.duration(value, locale: locale) }
        let levels = self.levels(locale: locale)
        guard validValues.contains(value), levels.indices.contains(value - 1) else { return "—" }
        return levels[value - 1]
    }

    public static func duration(_ minutes: Int) -> String {
        duration(minutes, locale: .current)
    }

    public static func duration(_ minutes: Int, locale: Locale) -> String {
        let hours = minutes / 60
        let remainder = minutes % 60
        if hours == 0 { return localized("\(remainder) min", locale: locale) }
        if remainder == 0 { return localized("\(hours) hr", locale: locale) }
        return localized("\(hours) hr \(remainder) min", locale: locale)
    }

    private static func localized(_ key: String.LocalizationValue, locale: Locale) -> String {
        var resource = LocalizedStringResource(key, bundle: .module)
        resource.locale = locale
        return String(localized: resource)
    }

    private func localized(_ key: String.LocalizationValue, locale: Locale) -> String {
        Self.localized(key, locale: locale)
    }
}
