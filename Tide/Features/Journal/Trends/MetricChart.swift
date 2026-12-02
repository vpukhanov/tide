import Charts
import SwiftUI
import TideShared

struct MetricChart: View {
    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .caption2) private var axisLabelWidth = 26.0
    @ScaledMetric(relativeTo: .caption2) private var plotHeight = 87.0
    @ScaledMetric(relativeTo: .caption2) private var markerHeight = 20.0
    @State private var touchedDate: Date?

    let plot: JournalMetricPlot?
    let dates: JournalChartDates
    let selectedDay: TideDay?
    let selectedEntry: CheckIn?
    let medicationEvent: MedicationChange?
    let medicationMarkers: [MedicationChange]
    let selectDay: (TideDay?) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.sm) {
            metricHeading
                .font(.subheadline.weight(.semibold))

            VStack(spacing: 0) {
                chart
                if !medicationMarkers.isEmpty {
                    medicationAccessibilityLane
                }
            }
        }
        .onChange(of: touchedDate) { _, date in
            selectDay(date.map(dates.day(at:)))
        }
    }

    private var chart: some View {
        Chart {
            if let plot {
                metricMarks(plot)
            } else {
                RuleMark(xStart: .value("Date", dates.domain.lowerBound),
                         xEnd: .value("Date", dates.domain.upperBound),
                         y: .value("Medication changes", 0.0))
                    .foregroundStyle(TidePalette.stroke)
                    .accessibilityHidden(true)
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
        .chartYScale(domain: plot?.domain ?? 0...1)
        // Let Charts coordinate selection with the enclosing scroll view.
        .chartXSelection(value: $touchedDate)
        .chartYAxis {
            if let plot {
                AxisMarks(position: .leading, values: plot.ticks) { tick in
                    AxisGridLine().foregroundStyle(TidePalette.stroke)
                    AxisValueLabel {
                        if let amount = tick.as(Double.self) {
                            axisLabel(amount, for: plot.metric)
                        }
                    }
                }
            }
        }
        .chartXAxis(.hidden)
        .chartOverlay { proxy in medicationLane(using: proxy) }
        .frame(height: plotHeight)
        .accessibilityLabel(chartLabel)
        .overlay {
            if let plot, plot.points.isEmpty, touchedDate == nil {
                Text("No answers in this range.")
                    .font(.caption)
                    .foregroundStyle(TidePalette.secondary)
                    .allowsHitTesting(false)
            }
        }
    }

    private var chartLabel: Text {
        if let plot { return Text("\(plot.metric.title) history") }
        return Text("Medication history")
    }

    private func metricMarks(_ plot: JournalMetricPlot) -> some ChartContent {
        let metric = plot.metric
        return ForEach(plot.points) { point in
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
                .accessibilityLabel(point.day.formatted(.dateTime.month(.wide).day().year().locale(locale)))
                .accessibilityValue(metric.display(point.value))
        }
    }

    private func axisLabel(_ amount: Double, for metric: Metric) -> some View {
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

    @ViewBuilder
    private func medicationLane(using proxy: ChartProxy) -> some View {
        if !medicationMarkers.isEmpty, let plotFrame = proxy.plotFrame {
            GeometryReader { geometry in
                let plot = geometry[plotFrame]
                ForEach(medicationMarkers, id: \.day) { marker in
                    if let x = proxy.position(forX: marker.day.chartDate) {
                        medicationMarker(marker)
                            .position(x: plot.minX + x, y: geometry.size.height + markerHeight / 2)
                    }
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    private func medicationMarker(_ marker: MedicationChange) -> some View {
        Image(systemName: marker.day == selectedDay ? "pill.fill" : "pill")
            .font(.caption2.weight(.semibold))
            .foregroundStyle(TidePalette.accent)
    }

    private var medicationAccessibilityLane: some View {
        Color.clear
            .frame(height: markerHeight)
            .accessibilityChildren {
                HStack(spacing: 0) {
                    ForEach(medicationMarkers, id: \.day) { marker in
                        Rectangle()
                            .accessibilityLabel(medicationMarkerLabel(marker))
                            .accessibilityValue(MedicationChangeTooltip.accessibilitySummary(for: marker, locale: locale))
                    }
                }
            }
    }

    private func medicationMarkerLabel(_ marker: MedicationChange) -> Text {
        let date = marker.day.formatted(.dateTime.month(.wide).day().year().locale(locale))
        return marker.isBaseline ? Text("Medication list on \(date)") : Text("Medication changes on \(date)")
    }

    private func dateAnnotation(_ day: TideDay) -> some View {
        VStack(alignment: .leading, spacing: TideSpacing.xs) {
            Text(day.formatted(.dateTime.month(.abbreviated).day().year().locale(locale)))
                .fontWeight(.semibold)
            if let medicationEvent {
                MedicationChangeTooltip(event: medicationEvent)
            } else if selectedEntry == nil {
                Text("No check-in")
            }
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
        if let plot {
            metricHeading(plot.metric)
        } else {
            Text("Medications")
                .foregroundStyle(TidePalette.accent)
                .accessibilityAddTraits(.isHeader)
        }
    }

    @ViewBuilder
    private func metricHeading(_ metric: Metric) -> some View {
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
