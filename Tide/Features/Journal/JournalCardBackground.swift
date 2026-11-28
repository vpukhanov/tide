import SwiftUI
import TideShared

struct JournalCardBackground: View {
    let cornerRadius: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius)
        shape.fill(TidePalette.sea.gradient)
            .overlay {
                shape.fill(RadialGradient(colors: [TidePalette.foam.opacity(0.17), .clear],
                                          center: .topTrailing, startRadius: 0, endRadius: 320))
            }
    }
}
