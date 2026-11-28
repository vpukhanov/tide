import SwiftUI
import TideShared

struct EmptyJournalView: View {
    let today: TideDay
    let startCheckIn: () -> Void

    var body: some View {
        ScrollView {
            TodaySummary(day: today, entry: nil, isFirstCheckIn: true, action: startCheckIn)
                .frame(maxWidth: 460)
                .padding(.horizontal, TideSpacing.gutter)
                .padding(.vertical, TideSpacing.lg)
                .frame(maxWidth: .infinity)
        }
        .defaultScrollAnchor(.center, for: .alignment)
        .scrollBounceBehavior(.basedOnSize)
    }
}

#Preview("Empty Journal") {
    EmptyJournalView(today: .today, startCheckIn: {})
}

#Preview("Empty Journal with Large Text") {
    EmptyJournalView(today: .today, startCheckIn: {})
        .environment(\.dynamicTypeSize, .accessibility3)
}
