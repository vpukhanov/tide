import Foundation
import Observation

@MainActor
@Observable
public final class CheckInRoute {
    public enum Request: Equatable, Sendable {
        case today
        case day(TideDay, answers: CheckInAnswers = CheckInAnswers())
    }

    private struct Busy: Error, CustomLocalizedStringResourceConvertible {
        var localizedStringResource: LocalizedStringResource {
            "Finish the pending check-in in Tide first."
        }
    }

    public static let shared = CheckInRoute()
    public private(set) var pending: Request?

    public init() {}

    /// Widget, reminder and URL taps follow the local day when the editor opens.
    public func requestOpen() {
        if pending == nil { pending = .today }
    }

    /// Keep an explicit day stable until presentation, even across midnight.
    public func requestOpen(on day: TideDay, answers: CheckInAnswers = CheckInAnswers()) throws {
        let request = Request.day(day, answers: answers)
        guard pending == nil || pending == request else { throw Busy() }
        pending = request
    }

    public func consumeOpenRequest() {
        pending = nil
    }
}
