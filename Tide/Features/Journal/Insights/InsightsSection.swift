import SwiftUI
import TideShared

struct InsightsSection: View {
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize

    let insights: [TideInsight]

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.md) {
            if let days = insights.first?.comparisonDays {
                let date = Text(days.dateRangeLabel(locale: locale))
                    .font(.footnote)
                    .foregroundStyle(TidePalette.secondary)
                ViewThatFits(in: .horizontal) {
                    HStack {
                        TideSectionTitle("Insights").fixedSize()
                        Spacer()
                        date.fixedSize()
                    }
                    VStack(alignment: .leading, spacing: TideSpacing.xs) {
                        TideSectionTitle("Insights")
                        date
                    }
                }
            }
            ForEach(insights) { insight in
                HStack(alignment: .top, spacing: TideSpacing.md) {
                    if !typeSize.isAccessibilitySize {
                        symbols(for: insight)
                    }
                    VStack(alignment: .leading, spacing: TideSpacing.xs) {
                        Text(insight.title)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(TidePalette.ink)
                            .accessibilityAddTraits(.isHeader)
                        Text(insight.summary)
                            .font(.subheadline)
                            .foregroundStyle(TidePalette.secondary)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func symbols(for insight: TideInsight) -> some View {
        let paired = insight.metrics.count > 1
        return ZStack(alignment: .topLeading) {
            ForEach(insight.metrics) { metric in
                let second = metric != insight.metrics.first
                Image(systemName: metric.symbolName)
                    .font(.system(size: paired ? 12 : 15, weight: .semibold))
                    .foregroundStyle(metric.color)
                    .frame(width: paired ? 27 : 34, height: paired ? 27 : 34)
                    .background(metric.plotColor.opacity(0.16), in: .circle)
                    .background(TidePalette.paper, in: .circle)
                    .overlay { Circle().stroke(TidePalette.paper, lineWidth: 1.5) }
                    .padding(.top, second ? 16 : 0)
                    .padding(.leading, second ? 14 : 0)
            }
        }
        .frame(width: 42)
        .accessibilityHidden(true)
    }
}
