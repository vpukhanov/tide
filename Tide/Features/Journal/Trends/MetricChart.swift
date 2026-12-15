import Charts
import SwiftUI
import TideShared

struct MetricChart: View {
    @Environment(\.journalViewport) private var viewport
    @Environment(\.locale) private var locale
    @Environment(\.horizontalSizeClass) private var sizeClass
    @ScaledMetric(relativeTo: .caption2) private var plotHeight = 54.0
    @ScaledMetric(relativeTo: .caption2) private var markerHeight = 20.0
    @State private var touchedDate: Date?
    @State private var headingHeight: CGFloat = 0

    let plot: JournalMetricPlot?
    let dates: JournalChartDates
    let selectedDay: TideDay?
    let selectedEntry: CheckIn?
    let medicationEvent: MedicationChange?
    let medicationMarkers: [MedicationChange]
    let stacked: Bool
    let axisLabelWidth: CGFloat
    let selectDay: (TideDay?) -> Void

    private var height: CGFloat {
        if stacked { return plotHeight * 1.6 }
        return sizeClass == .regular ? plotHeight * 1.5 : plotHeight
    }

    var body: some View {
        VStack(spacing: 0) {
            if stacked {
                // The callout must clear the whole heading, including a wrapped answer.
                MetricChartHeading(metric: plot?.metric, entry: selectedEntry,
                                   isInspecting: selectedDay != nil, stacked: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.bottom, TideSpacing.xs)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { headingHeight = $0 }
            }
            chart
            if !medicationMarkers.isEmpty {
                medicationAccessibilityLane
            }
        }
        .zIndex(touchedDate == nil ? 0 : 1)
        .onChange(of: touchedDate) { _, date in
            selectDay(date.map(dates.day(at:)))
        }
        .onChange(of: dates.days) { touchedDate = nil }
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
            }
        }
        .chartXScale(domain: dates.domain)
        .chartYScale(domain: plot?.domain ?? 0...1)
        // Let Charts coordinate selection with the enclosing scroll view.
        .chartXSelection(value: $touchedDate)
        .chartYAxis {
            if let plot {
                AxisMarks(position: .trailing, values: plot.ticks) { tick in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.6, dash: [2, 3]))
                        .foregroundStyle(TidePalette.stroke)
                    AxisValueLabel {
                        if let amount = tick.as(Double.self) {
                            axisLabel(amount, for: plot.metric)
                        }
                    }
                }
            }
        }
        .chartPlotStyle { area in
            let tint = plot?.metric.plotColor ?? TidePalette.accent
            area.background {
                LinearGradient(colors: [tint.opacity(0.11), tint.opacity(0.025)],
                               startPoint: .top, endPoint: .bottom)
                    .clipShape(.rect(cornerRadius: TideSpacing.sm))
            }
        }
        .chartXAxis(.hidden)
        .chartOverlay { proxy in
            medicationLane(using: proxy)
            if touchedDate != nil, let selectedDay, let frame = proxy.plotFrame,
               let x = proxy.position(forX: selectedDay.chartDate) {
                GeometryReader { geometry in
                    let anchor = geometry[frame].minX + x
                    let width = geometry.size.width
                    let origin = geometry.frame(in: .global).minY
                    let visible = viewport.offsetBy(dx: 0, dy: -origin)
                    let top = -headingHeight
                    let bottom = geometry.size.height + (medicationMarkers.isEmpty ? 0 : markerHeight)
                    dateAnnotation(selectedDay)
                        .fixedSize(horizontal: false, vertical: true)
                        .visualEffect { content, label in
                            let offset = ChartTooltipPlacement.offset(for: label.size, at: anchor,
                                width: width, row: top...bottom, viewport: visible)
                            return content.offset(offset)
                        }
                }
                .allowsHitTesting(false)
            }
        }
        .frame(height: height)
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
        let color = metric.plotColor
        let isDense = dates.days.lowerBound.distance(to: dates.days.upperBound) > 45
        return ForEach(plot.points) { point in
            if !isDense {
                RuleMark(x: .value("Date", point.day.chartDate),
                         yStart: .value(metric.title, plot.domain.lowerBound),
                         yEnd: .value(metric.title, plot.chartValue(point.value)))
                    .foregroundStyle(LinearGradient(colors: [color.opacity(0.28), color.opacity(0.01)],
                                                    startPoint: .top, endPoint: .bottom))
                    .lineStyle(StrokeStyle(lineWidth: 5, lineCap: .round))
                    .accessibilityHidden(true)
            }
            LineMark(x: .value("Date", point.day.chartDate),
                     y: .value(metric.title, plot.chartValue(point.value)),
                     series: .value("Adjacent days", point.segment))
                .foregroundStyle(color)
                .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round))
                .accessibilityHidden(true)
            PointMark(x: .value("Date", point.day.chartDate),
                      y: .value(metric.title, plot.chartValue(point.value)))
                .foregroundStyle(color)
                .symbolSize(point.day == selectedDay ? 78 : (isDense ? 14 : 34))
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
        .font(.footnote)
        .foregroundStyle(TidePalette.ink)
        .padding(.vertical, TideSpacing.xs)
        .padding(.horizontal, TideSpacing.sm)
        .background {
            RoundedRectangle(cornerRadius: TideSpacing.sm)
                .fill(TidePalette.paper)
                .strokeBorder(TidePalette.stroke)
        }
    }
}

enum ChartTooltipPlacement {
    // Prefer above the heading. If it has scrolled under the toolbar, flip below the plot.
    static func offset(for size: CGSize, at x: CGFloat, width: CGFloat,
                       row: ClosedRange<CGFloat>, viewport: CGRect) -> CGSize {
        let gap = TideSpacing.xs
        let left = max(0, min(x - size.width / 2, width - size.width))
        let above = row.lowerBound - gap - size.height
        let first = viewport.minY + gap
        let last = viewport.maxY - gap - size.height
        let y = above >= first ? above : max(first, min(row.upperBound + gap, last))
        return CGSize(width: left, height: y)
    }
}

struct MetricChartHeading: View {
    @ScaledMetric(relativeTo: .subheadline) private var valueWidth: CGFloat = 110

    let metric: Metric?
    let entry: CheckIn?
    let isInspecting: Bool
    let stacked: Bool

    var body: some View {
        if let metric {
            let title = HStack(spacing: TideSpacing.xs) {
                Image(systemName: metric.symbolName)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(metric.color)
                    .accessibilityHidden(true)
                Text(metric.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(TidePalette.ink)
                    .accessibilityAddTraits(.isHeader)
            }
            let value = Group {
                if let answer = entry?[metric] {
                    Text(metric.display(answer))
                } else if isInspecting {
                    Text("Not answered")
                } else {
                    Text(verbatim: "—")
                }
            }
            .font(.footnote)
            .foregroundStyle(TidePalette.secondary)
            if stacked {
                ViewThatFits(in: .horizontal) {
                    HStack {
                        title.fixedSize()
                        Spacer()
                        value.fixedSize()
                    }
                    VStack(alignment: .leading, spacing: TideSpacing.xs) {
                        title
                        value
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: TideSpacing.xs) {
                    title.fixedSize()
                    // Reading another day should never push its plot sideways.
                    value.frame(width: valueWidth, alignment: .leading)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        } else {
            Text("Medications")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(TidePalette.accent)
                .accessibilityAddTraits(.isHeader)
        }
    }
}
