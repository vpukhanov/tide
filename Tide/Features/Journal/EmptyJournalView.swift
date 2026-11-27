import SwiftUI
import TideShared

struct EmptyJournalView: View {
    @ScaledMetric(relativeTo: .largeTitle) private var titleSize = 40.0

    let startCheckIn: () -> Void
    let openSettings: () -> Void

    var body: some View {
        ScrollView {
            welcomeCard
                .frame(maxWidth: 460)
                .padding(.horizontal, TideSpacing.gutter)
                .padding(.vertical, TideSpacing.lg)
                .frame(maxWidth: .infinity)
        }
        .defaultScrollAnchor(.center, for: .alignment)
        .scrollBounceBehavior(.basedOnSize)
        .background(TidePalette.paper.ignoresSafeArea())
    }

    private var welcomeCard: some View {
        let shape = RoundedRectangle(cornerRadius: TideSpacing.xxl)

        return VStack(alignment: .leading, spacing: TideSpacing.xl) {
            HStack {
                Image(systemName: "water.waves")
                    .font(.title2.weight(.medium))
                    .foregroundStyle(TidePalette.foam)
                    .accessibilityHidden(true)
                Spacer(minLength: TideSpacing.sm)
                settingsButton
            }

            VStack(alignment: .leading, spacing: TideSpacing.md) {
                Text("How are you feeling today?")
                    .font(.system(size: titleSize, design: .serif))
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)
                Text("Answer five questions about sleep, rest, mood, energy, and irritability. Over time, you can see how they change.")
                    .font(.body)
                    .foregroundStyle(TidePalette.foam)
            }
            .fixedSize(horizontal: false, vertical: true)

            Button(action: startCheckIn) {
                Label("Start my first check-in", systemImage: "plus")
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, TideSpacing.lg)
                    .padding(.vertical, TideSpacing.sm)
                    .frame(minHeight: TideSpacing.touchTarget)
                    .foregroundStyle(TidePalette.sea)
                    .background(TidePalette.foam, in: .capsule)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("first-check-in")
        }
        .padding(TideSpacing.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            shape.fill(TidePalette.sea.gradient)
            shape.fill(RadialGradient(colors: [TidePalette.foam.opacity(0.17), .clear],
                                      center: .topTrailing, startRadius: 0, endRadius: 320))
        }
    }

    private var settingsButton: some View {
        Button(action: openSettings) {
            Label("Settings", systemImage: "gearshape")
                .labelStyle(.iconOnly)
                .font(.body.weight(.semibold))
                .foregroundStyle(TidePalette.foam)
                .padding(TideSpacing.sm)
                .frame(minWidth: TideSpacing.touchTarget, minHeight: TideSpacing.touchTarget)
                .background(.white.opacity(0.12), in: .circle)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

#Preview("Empty Journal") {
    EmptyJournalView(startCheckIn: {}, openSettings: {})
}

#Preview("Empty Journal with Large Text") {
    EmptyJournalView(startCheckIn: {}, openSettings: {})
        .environment(\.dynamicTypeSize, .accessibility3)
}
