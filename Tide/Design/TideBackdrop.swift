import SwiftUI
import TideShared

/// A wash of colour at the top edge, fading into an uninterrupted reading surface.
struct TideBackdrop: View {
    var body: some View {
        TidePalette.paper
            .overlay(alignment: .top) {
                LinearGradient(colors: TidePalette.backdrop, startPoint: .topLeading, endPoint: .bottomTrailing)
                .frame(height: 350)
                .mask(LinearGradient(colors: [.white, .white.opacity(0.72), .clear],
                                     startPoint: .top, endPoint: .bottom))
            }
            .ignoresSafeArea()
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }
}
