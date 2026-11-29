import SwiftUI
import TideShared

struct MetricQuestionHeader: View {
    let metric: Metric

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: TideSpacing.xs) {
            Image(systemName: metric.symbolName)
                .foregroundStyle(TidePalette.secondary)
                .accessibilityHidden(true)
            Text(metric.question)
                .foregroundStyle(TidePalette.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
        }
        .font(.headline)
    }
}
