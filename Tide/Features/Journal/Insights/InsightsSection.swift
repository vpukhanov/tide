import SwiftUI
import TideShared

struct InsightsSection: View {
    let insights: [TideInsight]
    let inset: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.md) {
            TideSectionTitle("Insights")
            cards
        }
    }

    private var cards: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: TideSpacing.md) {
                ForEach(insights) { insight in
                    InsightCard(insight: insight)
                        .containerRelativeFrame(.horizontal) { width, _ in
                            insights.count == 1 ? width : min(width * 0.84, 320)
                        }
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned)
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        .contentMargins(.horizontal, inset, for: .scrollContent)
        .padding(.horizontal, -inset)
    }
}

private struct InsightCard: View {
    @Environment(\.locale) private var locale

    let insight: TideInsight

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.sm) {
            Text(insight.title)
                .font(.system(.headline, design: .serif))
                .foregroundStyle(TidePalette.ink)
                .accessibilityAddTraits(.isHeader)
            Text(insight.summary)
                .font(.subheadline)
            Text(insight.comparisonDays.dateRangeLabel(locale: locale))
                .font(.footnote)
        }
        .foregroundStyle(TidePalette.secondary)
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(TideSpacing.lg)
        .background(TidePalette.inset, in: .rect(cornerRadius: TideSpacing.md))
    }
}
