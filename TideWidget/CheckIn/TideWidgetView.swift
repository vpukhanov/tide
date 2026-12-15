import SwiftUI
import TideShared
import WidgetKit

struct TideWidgetView: View {
    @Environment(\.widgetContentMargins) private var contentMargins
    @Environment(\.widgetRenderingMode) private var renderingMode
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.showsWidgetContainerBackground) private var showsBackground

    let entry: TideWidgetEntry

    private var usesPalette: Bool {
        renderingMode == .fullColor && showsBackground
    }

    var body: some View {
        Button(intent: OpenCheckInIntent()) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    TideMark()
                        .foregroundStyle(usesPalette ? TidePalette.accent : .primary)
                        .widgetAccentable()
                    Text(verbatim: "Tide")
                        .font(.headline)
                }
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                TideCurrent()
                    .padding(.leading, -contentMargins.leading)
                    .padding(.trailing, -contentMargins.trailing)
                    .layoutPriority(-1)
                Text("Check-in")
                    .font(typeSize >= .xxxLarge ? .title3.bold() : .title2.bold())
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                HStack(spacing: 4) {
                    Image(systemName: entry.saved ? "checkmark.circle.fill" : "arrow.up.right")
                        .foregroundStyle(usesPalette ? TidePalette.accent : .primary)
                        .widgetAccentable()
                        .accessibilityHidden(true)
                    (entry.saved ? Text("Saved today") : Text("Ready to log"))
                        .foregroundStyle(usesPalette ? TidePalette.secondary : .primary)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                }
                .font(.footnote.weight(.medium))
                .privacySensitive()
            }
            .foregroundStyle(usesPalette ? TidePalette.ink : .primary)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .padding(contentMargins)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityInputLabels([Text("Check-in")])
        .accessibilityHint("Opens today’s check-in.")
        .containerBackground(for: .widget) {
            TidePalette.paper.overlay {
                LinearGradient(colors: TidePalette.backdrop, startPoint: .topLeading, endPoint: .bottomTrailing)
                    .mask(LinearGradient(colors: [.white, .clear], startPoint: .top, endPoint: .bottom))
            }
        }
    }
}

#Preview("Ready", as: .systemSmall) {
    TideWidget()
} timeline: {
    TideWidgetEntry(date: .now, saved: false)
}

#Preview("Saved", as: .systemSmall) {
    TideWidget()
} timeline: {
    TideWidgetEntry(date: .now, saved: true)
}
