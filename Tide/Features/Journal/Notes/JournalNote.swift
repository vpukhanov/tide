import Foundation
import TideShared

enum JournalNoteKind: String, Equatable, Sendable {
    case shorterSleepHigherEnergy
    case shorterSleepStillRested
    case longerSleepLowerEnergy
    case lowerMoodLowerEnergy
    case higherIrritabilityShorterSleep
    case higherIrritabilityLongerSleep
    case higherIrritabilityLowerEnergy
    case higherIrritabilityHigherEnergy
    case moodLower, moodHigher
    case energyLower, energyHigher
    case irritabilityLower, irritabilityHigher
    case restednessLower, restednessHigher
    case sleepLower, sleepHigher

    var metrics: [Metric] {
        switch self {
        case .shorterSleepHigherEnergy, .longerSleepLowerEnergy: [.sleep, .energy]
        case .shorterSleepStillRested: [.sleep, .restedness]
        case .lowerMoodLowerEnergy: [.mood, .energy]
        case .higherIrritabilityShorterSleep, .higherIrritabilityLongerSleep: [.irritability, .sleep]
        case .higherIrritabilityLowerEnergy, .higherIrritabilityHigherEnergy: [.irritability, .energy]
        case .moodLower, .moodHigher: [.mood]
        case .energyLower, .energyHigher: [.energy]
        case .irritabilityLower, .irritabilityHigher: [.irritability]
        case .restednessLower, .restednessHigher: [.restedness]
        case .sleepLower, .sleepHigher: [.sleep]
        }
    }
}

struct JournalNote: Equatable, Identifiable, Sendable {
    let kind: JournalNoteKind
    let stretch: ClosedRange<TideDay>
    let stretchMedians: [Metric: Double]
    let usualMedians: [Metric: Double]
    let medicationChangeDay: TideDay?
    let earlierMatchCount: Int
    let mostRecentEarlierStretch: ClosedRange<TideDay>?

    var id: String { kind.rawValue }

    var metrics: [Metric] { kind.metrics }
}

enum JournalNoteDismissals {
    static let defaultsKey = "dismissedJournalNoteKind"

    static func visibleNote(_ note: JournalNote?, dismissedKind: String?) -> JournalNote? {
        guard let note else { return nil }
        return note.kind.rawValue == dismissedKind ? nil : note
    }

    static func reconciledKind(dismissedKind: String?, candidate: JournalNote?, todaySaved: Bool) -> String? {
        guard let dismissedKind, !dismissedKind.isEmpty else { return nil }
        guard todaySaved else { return dismissedKind }
        guard let candidate else { return nil }
        return candidate.kind.rawValue == dismissedKind ? dismissedKind : nil
    }
}
