import Charts
import SwiftUI
import TideShared

struct MetricChart: View {
    @ScaledMetric(relativeTo: .caption2) private var axisLabelWidth = 26.0
    @ScaledMetric(relativeTo: .caption2) private var plotHeight = 87.0
    @State private var touchedDate: Date?

    let metric: Metric
    let days: ClosedRange<TideDay>
    let points: [JournalTrendSeries.Point]
    let selectedDay: TideDay?
    let selectedEntry: CheckIn?
    @Binding var selection: Date?

    private var yTicks: [Double] {
        let range = metric.validValues
        guard metric == .sleep else {
            return [Double(range.lowerBound), 3, Double(range.upperBound)]
        }
        let minimumHours = Double(range.lowerBound) / 60
        let maximumHours = Double(range.upperBound) / 60
        let values = points.map { value($0.entry) }
        let minimum = values.min() ?? minimumHours
        let maximum = values.max() ?? maximumHours
        let low = max(minimumHours, (minimum / 2).rounded(.down) * 2 - 2)
        let high = min(maximumHours, max(low + 4, (maximum / 2).rounded(.up) * 2 + 2))
        return [low, (low + high) / 2, high]
    }

    var body: some View {
        let ticks = yTicks
        VStack(alignment: .leading, spacing: TideSpacing.sm) {
            metricHeading
                .font(.subheadline.weight(.semibold))

            Chart {
                ForEach(points) { point in
                    LineMark(x: .value("Date", point.entry.day.chartDate),
                             y: .value(metric.title, value(point.entry)),
                             series: .value("Adjacent days", point.segment))
                        .foregroundStyle(metric.color)
                        .lineStyle(StrokeStyle(lineWidth: 1.8, lineCap: .round))
                        .accessibilityHidden(true)
                    PointMark(x: .value("Date", point.entry.day.chartDate),
                              y: .value(metric.title, value(point.entry)))
                        .foregroundStyle(metric.color)
                        .symbolSize(point.entry.day == selectedDay ? 48 : 13)
                        .accessibilityLabel(point.entry.day.formatted(.dateTime.month(.wide).day().year()))
                        .accessibilityValue(metric.display(Double(point.entry[metric])))
                }
                if let selectedDay, days.contains(selectedDay) {
                    RuleMark(x: .value("Selected date", selectedDay.chartDate))
                        .foregroundStyle(TidePalette.secondary.opacity(0.60))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                        .accessibilityHidden(true)
                    .annotation(position: .top, spacing: TideSpacing.xs,
                                overflowResolution: .init(x: .fit(to: .chart), y: .fit(to: .chart))) {
                        if touchedDate != nil { dateAnnotation(selectedDay) }
                    }
                }
            }
            .chartXScale(domain: days.lowerBound.chartDate.addingTimeInterval(-43200)
                         ... days.upperBound.chartDate.addingTimeInterval(43200))
            .chartYScale(domain: (ticks.first! - 0.15)...(ticks.last! + 0.15))
            // Let Charts coordinate selection with the enclosing scroll view.
            .chartXSelection(value: $touchedDate)
            .chartYAxis {
                AxisMarks(position: .leading, values: ticks) { tick in
                    AxisGridLine().foregroundStyle(TidePalette.stroke)
                    AxisValueLabel {
                        if let amount = tick.as(Double.self) {
                            Group {
                                if metric == .sleep {
                                    Text("\(Int(amount))h")
                                } else {
                                    Text(Int(amount), format: .number)
                                }
                            }
                            .font(.caption2)
                            .foregroundStyle(TidePalette.secondary)
                            .frame(width: axisLabelWidth, alignment: .trailing)
                        }
                    }
                }
            }
            .chartXAxis(.hidden)
            .frame(height: plotHeight)
            .accessibilityLabel("\(metric.title) history")
        }
        .onChange(of: touchedDate) { _, date in
            selection = date.map {
                min(max($0, days.lowerBound.chartDate), days.upperBound.chartDate)
            }
        }
    }

    private func dateAnnotation(_ day: TideDay) -> some View {
        VStack(alignment: .leading, spacing: TideSpacing.xs) {
            Text(day.formatted(.dateTime.month(.abbreviated).day().year()))
                .fontWeight(.semibold)
            if selectedEntry == nil { Text("No check-in") }
        }
        .font(.caption)
        .foregroundStyle(TidePalette.ink)
        .padding(.vertical, TideSpacing.xs)
        .padding(.horizontal, TideSpacing.sm)
        .background(TidePalette.paper, in: .rect(cornerRadius: TideSpacing.sm))
        .overlay {
            RoundedRectangle(cornerRadius: TideSpacing.sm).strokeBorder(TidePalette.stroke)
        }
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private var metricHeading: some View {
        let title = Text(metric.title)
            .foregroundStyle(metric.color)
            .accessibilityAddTraits(.isHeader)
        if let selectedEntry {
            let value = Text(metric.display(Double(selectedEntry[metric])))
                .foregroundStyle(TidePalette.secondary)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: TideSpacing.sm) {
                    title.fixedSize()
                    Spacer(minLength: 0)
                    value.fixedSize()
                }
                VStack(alignment: .leading, spacing: TideSpacing.xs) {
                    title
                    value
                }
            }
        } else {
            title
        }
    }

    private func value(_ entry: CheckIn) -> Double {
        Double(entry[metric]) / (metric == .sleep ? 60 : 1)
    }
}
