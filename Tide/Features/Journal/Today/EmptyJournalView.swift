import SwiftUI
import TideShared

struct EmptyJournalView: View {
    @Environment(\.locale) private var locale
    let today: TideDay
    let startCheckIn: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: TideSpacing.md) {
                MoodBloom(level: nil, animates: true)
                    .frame(width: 152, height: 152)
                    .padding(.bottom, TideSpacing.sm)
                Text(today.formatted(.dateTime.weekday(.wide).month(.wide).day().locale(locale)))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(TidePalette.accent)
                Text("How are you feeling today?")
                    .font(.title.bold())
                    .foregroundStyle(TidePalette.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("Answer any questions you’d like about your day.")
                    .foregroundStyle(TidePalette.secondary)
                Button(action: startCheckIn) {
                    Label("Start my first check-in", systemImage: "plus")
                        .font(.headline)
                        .foregroundStyle(TidePalette.onAccent)
                        .padding(.horizontal, TideSpacing.lg)
                        .padding(.vertical, TideSpacing.md)
                        .frame(minHeight: TideSpacing.touchTarget)
                        .background(TidePalette.accent, in: .capsule)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("first-check-in")
                .padding(.top, TideSpacing.sm)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: 340)
            .padding(TideSpacing.gutter)
            .frame(maxWidth: .infinity)
        }
        .defaultScrollAnchor(.center, for: .alignment)
        .scrollBounceBehavior(.basedOnSize)
        .background {
            RadialGradient(colors: [Metric.mood.plotColor.opacity(0.13), .clear],
                           center: UnitPoint(x: 0.5, y: 0.36), startRadius: 0, endRadius: 220)
        }
    }
}

#Preview("Empty Journal") {
    EmptyJournalView(today: .today, startCheckIn: {})
        .background(TideBackdrop())
}

#Preview("Empty Journal with Large Text") {
    EmptyJournalView(today: .today, startCheckIn: {})
        .environment(\.dynamicTypeSize, .accessibility3)
        .background(TideBackdrop())
}
