import AppIntents
import Foundation
import TideShared

struct OpenYesterdayIntent: AppIntent {
    static let title: LocalizedStringResource = "Open Yesterday’s Check-In"
    static let description: IntentDescription? = IntentDescription("Add or edit yesterday’s check-in in Tide.")
    static let supportedModes: IntentModes = .foreground(.immediate)
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresLocalDeviceAuthentication

    @MainActor
    func perform() async throws -> some IntentResult {
        try CheckInRoute.shared.requestOpen(on: TideDay.today.adding(-1))
        return .result()
    }
}

struct OpenCheckInOnDateIntent: AppIntent {
    static let title: LocalizedStringResource = "Open Check-In by Date"
    static let description: IntentDescription? = IntentDescription("Open a specific day in Tide to review or fill in a check-in.")
    static let supportedModes: IntentModes = .foreground(.immediate)
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresLocalDeviceAuthentication

    @Parameter(title: "Date", description: "The local calendar day to open.", kind: .date,
               requestValueDialog: "Which day would you like to open?")
    var date: Date

    @Dependency private var store: CheckInStore

    static var parameterSummary: some ParameterSummary {
        Summary("Open check-in for \(\.$date)")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        let day = TideDay(date)
        if day > .today {
            // A change in time zone can put an existing check-in ahead of the local day.
            try store.reloadForIntent()
            guard store[day] != nil else { throw CheckInInputError.futureDay }
        }
        try CheckInRoute.shared.requestOpen(on: day)
        return .result()
    }
}

@available(iOS 27.3, *)
extension OpenYesterdayIntent: ToolIntent {}

@available(iOS 27.3, *)
extension OpenCheckInOnDateIntent: ToolIntent {}
