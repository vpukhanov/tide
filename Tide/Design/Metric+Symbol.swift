import TideShared

extension Metric {
    var symbolName: String {
        switch self {
        case .mood: "water.waves"
        case .energy: "bolt.fill"
        case .irritability: "waveform.path"
        case .restedness: "sun.max.fill"
        case .sleep: "moon.stars.fill"
        }
    }
}
