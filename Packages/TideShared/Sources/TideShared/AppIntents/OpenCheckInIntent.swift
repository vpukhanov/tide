import AppIntents

public struct OpenCheckInIntent: AppIntent {
    public static let title: LocalizedStringResource = "Open Daily Check-In"
    public static let description: IntentDescription? = IntentDescription("Open today's check-in in Tide.")
    public static let supportedModes: IntentModes = .foreground(.immediate)
    public static var allowedExecutionTargets: ExecutionTargets { .main }

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        CheckInRoute.shared.requestOpen()
        return .result()
    }
}
