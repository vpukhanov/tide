import AppIntents
import SwiftUI
import TideShared

struct CheckInStatusIntent: SnippetIntent {
    static let title: LocalizedStringResource = "Get Today’s Check-In Status"
    static let description: IntentDescription? = IntentDescription(
        "Check whether you saved an entry today and how many questions you answered, without reading your answers."
    )
    static let supportedModes: IntentModes = .background
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresLocalDeviceAuthentication
    static var allowedExecutionTargets: ExecutionTargets { .main }

    @Dependency private var store: CheckInStore

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<CheckInStatus> & ProvidesDialog & ShowsSnippetView {
        try store.reloadForIntent()
        let today = TideDay.today
        let status = CheckInStatus(day: today, entry: store[today])
        return .result(value: status, dialog: IntentDialog(status.message), view: CheckInStatusView(status: status))
    }
}

@available(iOS 27.3, *)
extension CheckInStatusIntent: ToolIntent {}

struct CheckInStatus: TransientAppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Check-In Status"
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresLocalDeviceAuthentication

    @Property(title: "Date") var date: Date
    @Property(title: "Entry Saved Today") var isSaved: Bool
    @Property(title: "Questions Answered") var answeredCount: Int

    init() {}

    init(day: TideDay, entry: CheckIn?) {
        date = day.date(hour: 12)
        isSaved = entry != nil
        answeredCount = CheckInDraft(entry).answeredCount
    }

    var message: LocalizedStringResource {
        guard isSaved else { return "No check-in saved today." }
        guard answeredCount > 0 else { return "An entry is saved today. No ratings recorded." }
        return "Saved today. You answered \(answeredCount) of \(Metric.allCases.count) questions."
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: message)
    }
}

@available(iOS 27.3, *)
extension CheckInStatus: SnippetRepresentableEntity {
    static var snippet: some EntitySnippetContent<CheckInStatus> {
        CardSnippet(supportedFamilies: [.standard]) { status, _ in
            CheckInStatusView(status: status)
        }
    }
}

private struct CheckInStatusView: View {
    let status: CheckInStatus

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.sm) {
            Label {
                Text(status.date, format: .dateTime.weekday().month().day())
            } icon: {
                Image(systemName: status.isSaved ? "checkmark.circle.fill" : "water.waves")
                    .foregroundStyle(TidePalette.accent)
            }
            .font(.subheadline)
            Text(status.message).font(.headline)
            Button(intent: OpenCheckInIntent()) {
                if status.isSaved {
                    Label("Edit today’s check-in", systemImage: "pencil")
                } else {
                    Label("Check In", systemImage: "plus")
                }
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .privacySensitive()
    }
}

extension CheckInStore {
    /// Don't answer with the previous snapshot if a background refresh fails.
    func reloadForIntent() throws {
        reload()
        if loadFailed { throw JournalReadError() }
    }
}

struct JournalReadError: Error, CustomLocalizedStringResourceConvertible {
    var localizedStringResource: LocalizedStringResource { "Tide couldn’t open your saved check-ins." }
}
