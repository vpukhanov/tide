import SwiftUI
import TideShared

struct TideSectionTitle: View {
    let title: LocalizedStringKey

    init(_ title: LocalizedStringKey) { self.title = title }

    var body: some View {
        Text(title)
            .font(.system(.title2, design: .serif))
            .foregroundStyle(TidePalette.ink)
            .accessibilityAddTraits(.isHeader)
    }
}
