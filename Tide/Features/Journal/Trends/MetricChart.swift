import Charts
import SwiftUI
import TideShared

struct MetricChart: View {
    @ScaledMetric(relativeTo: .caption2) private var axisLabelWidth = 26.0
    @ScaledMetric(relativeTo: .caption2) private var plotHeight = 87.0
    @State private var touchedDate: Date?

    let plot: JournalMetricPlot
    let dates: JournalChartDates
    let selectedDay: TideDay?
    let selectedEntry: CheckIn?
    let selectDay: (TideDay?) -> Void

    private var metric: Metric { plot.metric }

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.sm) {
            metricHeading
                .font(.subheadline.weight(.semibold))

            Chart {
                ForEach(plot.points) { point in
                    LineMark(x: .value("Date", point.day.chartDate),
                             y: .value(metric.title, plot.chartValue(point.value)),
                             series: .value("Adjacent days", point.segment))
                        .foregroundStyle(metric.color)
                        .lineStyle(StrokeStyle(lineWidth: 1.8, lineCap: .round))
                        .accessibilityHidden(true)
                    PointMark(x: .value("Date", point.day.chartDate),
                              y: .value(metric.title, plot.chartValue(point.value)))
                        .foregroundStyle(metric.color)
                        .symbolSize(point.day == selectedDay ? 48 : 13)
                        .accessibilityLabel(point.day.formatted(.dateTime.month(.wide).day().year()))
                        .accessibilityValue(metric.display(point.value))
                }
                if let selectedDay, dates.days.contains(selectedDay) {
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
            .chartXScale(domain: dates.domain)
            .chartYScale(domain: plot.domain)
            // Let Charts coordinate selection with the enclosing scroll view.
            .chartXSelection(value: $touchedDate)
            .chartYAxis {
                AxisMarks(position: .leading, values: plot.ticks) { tick in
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
            .overlay {
                if plot.points.isEmpty {
                    Text("No answers in this range.")
                        .font(.caption)
                        .foregroundStyle(TidePalette.secondary)
                        .allowsHitTesting(false)
                }
            }
        }
        .onChange(of: touchedDate) { _, date in
            selectDay(date.map(dates.day(at:)))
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
            let value = selectedEntry[metric].map { Text(metric.display($0)) } ?? Text("Not answered")
            let styledValue = value.foregroundStyle(TidePalette.secondary)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: TideSpacing.sm) {
                    title.fixedSize()
                    Spacer(minLength: 0)
                    styledValue.fixedSize()
                }
                VStack(alignment: .leading, spacing: TideSpacing.xs) {
                    title
                    styledValue
                }
            }
        } else {
            title
        }
    }

}
