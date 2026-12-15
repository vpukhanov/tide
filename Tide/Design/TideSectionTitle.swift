import SwiftUI
import TideShared

struct TideSectionTitle: View {
    let title: LocalizedStringKey

    init(_ title: LocalizedStringKey) { self.title = title }

    var body: some View {
        Text(title)
            .font(.title3.bold())
            .foregroundStyle(TidePalette.ink)
            .accessibilityAddTraits(.isHeader)
    }
}
