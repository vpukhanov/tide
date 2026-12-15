import SwiftUI
import TideShared

extension Metric {
    var color: Color {
        switch self {
        case .mood: TidePalette.accent
        case .energy: TidePalette.adaptive(0x9E5205, 0xFFC078)
        case .irritability: TidePalette.adaptive(0xAC355B, 0xFF9EAE)
        case .restedness: TidePalette.adaptive(0x2364A6, 0x8DCAFF)
        case .sleep: TidePalette.adaptive(0x6251B4, 0xC1B3FF)
        }
    }

    /// A lighter variant for graphical marks. Keep text and control fills on `color`.
    var plotColor: Color {
        switch self {
        case .mood: TidePalette.adaptive(0x009688, 0x59DBC3)
        case .energy: TidePalette.adaptive(0xC56B08, 0xFDB35C)
        case .irritability: TidePalette.adaptive(0xDE577D, 0xFF8C9D)
        case .restedness: TidePalette.adaptive(0x3887D5, 0x73BDFF)
        case .sleep: TidePalette.adaptive(0x8170D9, 0xB4A1FF)
        }
    }
}
