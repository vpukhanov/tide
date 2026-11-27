import Charts
import SwiftUI
import TideShared

struct MetricChart: View {
    @ScaledMetric(relativeTo: .caption2) private var axisLabelWidth = 26.0
    @ScaledMetric(relativeTo: .caption2) private var plotHeight = 87.0

    struct Point: Identifiable {
        let entry: CheckIn
        let segment: Int
        var id: TideDay { entry.day }
    }

    let metric: Metric
    let days: ClosedRange<TideDay>
    let records: [CheckIn]
    let selectedDay: TideDay?
    let selectedEntry: CheckIn?
    @Binding var selection: Date?

    private var points: [Point] {
        var segment = 0
        var previous: TideDay?
        return records.map { entry in
            if let previous, previous.distance(to: entry.day) > 1 { segment += 1 }
            previous = entry.day
            return Point(entry: entry, segment: segment)
        }
    }

    private var yTicks: [Double] {
        guard metric == .sleep else {
            return [1, 3, Double(metric.levels.count)]
        }
        let values = records.map { value($0) }
        let minimum = values.min() ?? 0
        let maximum = values.max() ?? 24
        let low = max(0, (minimum / 2).rounded(.down) * 2 - 2)
        let high = min(24, max(low + 4, (maximum / 2).rounded(.up) * 2 + 2))
        return [low, (low + high) / 2, high]
    }

    var body: some View {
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
                }
            }
            .chartXScale(domain: days.lowerBound.chartDate.addingTimeInterval(-43200)
                         ... days.upperBound.chartDate.addingTimeInterval(43200))
            .chartYScale(domain: (yTicks.first! - 0.15)...(yTicks.last! + 0.15))
            .chartXSelection(value: $selection)
            .chartYAxis {
                AxisMarks(position: .leading, values: yTicks) { tick in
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
