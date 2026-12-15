import SwiftUI
import TideShared

struct MetricQuestionHeader<Answer: View>: View {
    let metric: Metric
    @ViewBuilder var answer: () -> Answer

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.xs) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: TideSpacing.sm) {
                    title.fixedSize()
                    Spacer(minLength: 0)
                    answer().fixedSize()
                }
                VStack(alignment: .leading, spacing: TideSpacing.xs) {
                    title
                    answer()
                }
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(metric.color)

            Text(metric.question)
                .font(.subheadline)
                .foregroundStyle(TidePalette.secondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var title: some View {
        CheckInFieldTitle(title: Text(metric.title), symbol: metric.symbolName, color: metric.color)
    }
}

struct CheckInFieldTitle: View {
    @ScaledMetric(relativeTo: .headline) private var iconWidth: CGFloat = 22
    let title: Text
    let symbol: String
    let color: Color

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: TideSpacing.sm) {
            Image(systemName: symbol)
                .foregroundStyle(color)
                .frame(width: iconWidth)
                .accessibilityHidden(true)
            title.foregroundStyle(TidePalette.ink)
        }
        .font(.headline)
    }
}
