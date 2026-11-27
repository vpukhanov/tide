import SwiftUI
import TideShared

extension Metric {
    var color: Color {
        switch self {
        case .mood: TidePalette.accent
        case .energy: TidePalette.adaptive(0x8B591F, 0xEBC68F)
        case .irritability: TidePalette.adaptive(0x965152, 0xF0ACAC)
        case .restedness: TidePalette.adaptive(0x5C6230, 0xCDD79A)
        case .sleep: TidePalette.adaptive(0x4F5D8D, 0xB4C3FA)
        }
    }
}
