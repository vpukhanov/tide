import SwiftData

@Model
public final class ShownInsight {
    public private(set) var insightID = ""

    public init(insightID: String) {
        self.insightID = insightID
    }
}
