import SwiftUI
import TideShared

struct MetricQuestionHeader: View {
    let metric: Metric

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.xs) {
            Text(metric.title)
                .font(.headline)
                .foregroundStyle(TidePalette.ink)
                .accessibilityAddTraits(.isHeader)
            Text(metric.question)
                .font(.subheadline)
                .foregroundStyle(TidePalette.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
