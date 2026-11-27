import Observation

@MainActor
@Observable
public final class CheckInRoute {
    public static let shared = CheckInRoute()
    public private(set) var isOpenRequested = false

    private init() {}

    public func requestOpen() {
        isOpenRequested = true
    }

    public func consumeOpenRequest() {
        isOpenRequested = false
    }
}
