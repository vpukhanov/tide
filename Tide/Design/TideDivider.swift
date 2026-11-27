import SwiftUI
import TideShared

struct TideDivider: View {
    var body: some View {
        Divider().overlay(TidePalette.stroke)
            .accessibilityHidden(true)
    }
}
