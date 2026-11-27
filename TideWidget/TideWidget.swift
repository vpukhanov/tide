import SwiftUI
import TideShared
import WidgetKit

@main
struct TideWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: CheckInWidgetState.kind, provider: TideWidgetProvider()) { entry in
            TideWidgetView(entry: entry)
        }
        .configurationDisplayName("Tide Check-In")
        .description("Open your daily check-in at a glance.")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}
