import SwiftUI
import TideShared
import WidgetKit

struct TideWidgetView: View {
    @Environment(\.widgetContentMargins) private var contentMargins

    let entry: TideWidgetEntry

    var body: some View {
        Button(intent: OpenCheckInIntent()) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    TideMark()
                    Text(verbatim: "Tide").font(.system(.headline, design: .serif))
                }
                .foregroundStyle(TidePalette.foam)
                .widgetAccentable()
                Spacer(minLength: 10)
                Text("Check-in")
                    .font(.system(.title2, design: .serif))
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.75)
                Label(entry.saved ? "Saved today" : "Ready to log",
                      systemImage: entry.saved ? "checkmark.circle" : "arrow.up.right")
                    .font(.caption)
                    .foregroundStyle(TidePalette.foam)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .privacySensitive()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .padding(contentMargins)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityInputLabels([Text("Check-in")])
        .accessibilityHint("Opens today’s check-in.")
        .containerBackground(for: .widget) {
            TidePalette.sea.overlay { TideCurrent() }
        }
    }
}
