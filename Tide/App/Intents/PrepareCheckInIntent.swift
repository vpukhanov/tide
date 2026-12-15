import AppIntents
import Foundation
import TideShared

enum CheckInInputError: Error, CustomLocalizedStringResourceConvertible {
    case futureDay, missingAnswers, invalidSleep

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .futureDay: "Choose today or an earlier date for your check-in."
        case .missingAnswers: "Include a sleep duration or at least one rating for your check-in."
        case .invalidSleep: "Enter a sleep duration from 0 to 24 hours in whole minutes."
        }
    }
}

// Keep the fields independently editable in Shortcuts as well as fillable by Siri.
struct PrepareCheckInIntent: AppIntent {
    static let title: LocalizedStringResource = "Prepare Check-In"
    static let description: IntentDescription? = IntentDescription(
        "Fill in only the answers given. Open the draft in Tide for review without saving it."
    )
    static let supportedModes: IntentModes = .foreground(.immediate)
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresLocalDeviceAuthentication

    @Parameter(title: "Date", description: "The check-in day, today by default. Use the day you woke up for sleep.",
               kind: .date)
    var date: Date?

    @Parameter(title: "Sleep", description: "How long you slept before waking, from 0 to 24 hours.",
               defaultUnit: .hours)
    var sleep: Duration?

    @Parameter(title: "Restedness", description: "How rested you felt when you woke up.")
    var restedness: MorningRestedness?

    @Parameter(title: "Mood", description: "How pleasant the day felt overall.")
    var mood: DailyMood?

    @Parameter(title: "Energy", description: "Your energy level during the day.")
    var energy: DailyEnergy?

    @Parameter(title: "Irritability", description: "How irritable you felt during the day.")
    var irritability: DailyIrritability?

    static var parameterSummary: some ParameterSummary {
        Summary("Prepare check-in") {
            \.$date
            \.$sleep
            \.$restedness
            \.$mood
            \.$energy
            \.$irritability
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        try prepare(on: .today, route: .shared)
        return .result(dialog: "Review your draft in Tide and tap Save to record it.")
    }

    @MainActor
    func prepare(on today: TideDay, route: CheckInRoute) throws {
        let day = date.map { TideDay($0) } ?? today
        guard day <= today else { throw CheckInInputError.futureDay }
        var answers = CheckInAnswers(mood: mood?.rawValue, energy: energy?.rawValue,
                                     irritability: irritability?.rawValue, restedness: restedness?.rawValue)
        if let sleep {
            let (seconds, fraction) = sleep.components
            guard fraction == 0, seconds.isMultiple(of: 60),
                  Metric.sleep.validValues.contains(Int(seconds / 60)) else {
                throw CheckInInputError.invalidSleep
            }
            answers.sleep = Int(seconds / 60)
        }
        guard !answers.isEmpty else { throw CheckInInputError.missingAnswers }
        try route.requestOpen(on: day, answers: answers)
    }
}

@available(iOS 27.3, *)
extension PrepareCheckInIntent: ToolIntent {}

// The raw values match the answers stored by the check-in form.
enum DailyMood: Int, AppEnum {
    case veryUnpleasant = 1, unpleasant, neutral, pleasant, veryPleasant
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Mood"
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .veryUnpleasant: "Very unpleasant", .unpleasant: "Unpleasant", .neutral: "Neutral",
        .pleasant: "Pleasant", .veryPleasant: "Very pleasant"
    ]
}

enum DailyEnergy: Int, AppEnum {
    case exhausted = 1, low, moderate, energetic, veryEnergetic
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Energy"
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .exhausted: "Exhausted", .low: "Low", .moderate: "Moderate",
        .energetic: "Energetic", .veryEnergetic: "Very energetic"
    ]
}

enum DailyIrritability: Int, AppEnum {
    case none = 1, mild, moderate, strong, extreme
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Irritability"
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .none: "None", .mild: "Mild", .moderate: "Moderate", .strong: "Strong", .extreme: "Extreme"
    ]
}

enum MorningRestedness: Int, AppEnum {
    case notAtAll = 1, aLittle, mostly, completely
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Restedness"
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .notAtAll: "Not at all", .aLittle: "A little", .mostly: "Mostly", .completely: "Completely"
    ]
}
