import SwiftUI
import TideShared

struct MetricQuestionHeader: View {
    let metric: Metric

    var body: some View {
        Text(metric.question)
            .font(.headline)
            .foregroundStyle(TidePalette.ink)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }
}
