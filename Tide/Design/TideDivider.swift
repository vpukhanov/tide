import SwiftUI
import TideShared

struct TideDivider: View {
    var body: some View {
        Rectangle().fill(TidePalette.stroke).frame(height: 0.75)
            .accessibilityHidden(true)
    }
}
