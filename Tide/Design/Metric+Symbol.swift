import TideShared

extension Metric {
    var symbolName: String {
        switch self {
        case .mood: "face.smiling"
        case .energy: "bolt"
        case .irritability: "burst"
        case .restedness: "sun.max"
        case .sleep: "moon"
        }
    }
}
