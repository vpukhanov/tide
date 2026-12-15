import AppIntents

public struct OpenCheckInIntent: AppIntent {
    public static let title: LocalizedStringResource = "Open Daily Check-In"
    public static let description: IntentDescription? = IntentDescription("Open today's check-in in Tide.")
    public static let supportedModes: IntentModes = .foreground(.immediate)
    public static let authenticationPolicy: IntentAuthenticationPolicy = .requiresLocalDeviceAuthentication
    public static var allowedExecutionTargets: ExecutionTargets { .main }

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        CheckInRoute.shared.requestOpen()
        return .result()
    }
}

// The widget and existing shortcuts still use this same intent on 27.2.
@available(iOS 27.3, *)
extension OpenCheckInIntent: ToolIntent {}
