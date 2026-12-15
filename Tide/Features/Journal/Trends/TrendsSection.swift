import SwiftUI
import TideShared

struct TrendsSection: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let entries: [CheckIn]
    let medications: MedicationTimeline
    let today: TideDay
    @Binding var visibleMetrics: Set<Metric>
    let cursor: JournalDaySelection
    @Binding var period: JournalTrendPeriod

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.sm) {
            ViewThatFits(in: .horizontal) {
                if !typeSize.isAccessibilitySize {
                    HStack(spacing: TideSpacing.sm) {
                        TideSectionTitle("Trends").fixedSize()
                        Spacer(minLength: 0)
                        periodPicker.pickerStyle(.segmented)
                            .frame(minWidth: 204, maxWidth: 260, minHeight: TideSpacing.touchTarget)
                        metricsMenu
                    }
                    VStack(alignment: .leading, spacing: 0) {
                        HStack {
                            TideSectionTitle("Trends")
                            Spacer()
                            metricsMenu
                        }
                        periodPicker.pickerStyle(.segmented)
                            .frame(minWidth: 250, minHeight: TideSpacing.touchTarget)
                    }
                }
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        TideSectionTitle("Trends")
                        Spacer()
                        metricsMenu
                    }
                    periodPicker.pickerStyle(.menu)
                        .labelsHidden()
                        .frame(minHeight: TideSpacing.touchTarget)
                }
            }
            trendContent
                .animation(reduceMotion ? nil : .smooth(duration: 0.25), value: visibleMetrics)
        }
    }

    @ViewBuilder
    private var trendContent: some View {
        let range = period.range(through: today, earliest: entries.first?.day)
        let series = JournalTrendSeries(entries: entries, days: range)
        let markers = medications.events.filter { range.contains($0.day) }
        if series.isEmpty {
            trendStatus("No check-ins in this range.")
        } else if visibleMetrics.isEmpty, markers.isEmpty {
            trendStatus("Choose a metric to plot.")
        } else {
            TrendCharts(series: series, dates: JournalChartDates(days: range), visibleMetrics: visibleMetrics,
                        medications: medications, markers: markers, cursor: cursor)
        }
    }

    private var periodPicker: some View {
        Picker("Chart date range", selection: $period) {
            ForEach(JournalTrendPeriod.allCases) { Text($0.title).tag($0) }
        }
    }

    private var metricsMenu: some View {
        Menu {
            ForEach(Metric.allCases) { metric in
                Toggle(metric.title, isOn: Binding(
                    get: { visibleMetrics.contains(metric) },
                    set: { isVisible in
                        if isVisible {
                            visibleMetrics.insert(metric)
                        } else {
                            visibleMetrics.remove(metric)
                        }
                    }
                ))
                .menuActionDismissBehavior(.disabled)
            }
        } label: {
            let all = visibleMetrics.count == Metric.allCases.count
            Label("Metrics", systemImage: all ? "line.3.horizontal.decrease" : "line.3.horizontal.decrease.circle.fill")
                .labelStyle(.iconOnly)
                .font(.title3.weight(.medium))
                .foregroundStyle(TidePalette.accent)
                .frame(minWidth: TideSpacing.touchTarget, minHeight: TideSpacing.touchTarget)
                .contentShape(.rect)
        }
        .accessibilityIdentifier("trend-metrics")
    }

    private func trendStatus(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(TidePalette.secondary)
    }
}

private struct TrendCharts: View {
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .caption2) private var axisLabelWidth = 26.0
    @State private var inspectedMetric: Metric?

    let series: JournalTrendSeries
    let dates: JournalChartDates
    let visibleMetrics: Set<Metric>
    let medications: MedicationTimeline
    let markers: [MedicationChange]
    let cursor: JournalDaySelection

    private var readoutDay: TideDay {
        cursor.selectedDay ?? series.latestDay ?? dates.days.upperBound
    }

    var body: some View {
        let plots = series.plots.filter { visibleMetrics.contains($0.metric) }
        let medicationOnly = !markers.isEmpty && plots.allSatisfy { $0.points.isEmpty }
        ViewThatFits(in: .horizontal) {
            if !typeSize.isAccessibilitySize {
                grid(plots: plots, medicationOnly: medicationOnly, stacked: false)
            }
            grid(plots: plots, medicationOnly: medicationOnly, stacked: true)
        }
    }

    // A shared first column keeps every day aligned, even with longer translated titles.
    private func grid(plots: [JournalMetricPlot], medicationOnly: Bool, stacked: Bool) -> some View {
        // The first plot's callout occupies the range line. Keep its space while scrubbing.
        let inspectingFirst = cursor.selectedDay != nil && (medicationOnly || inspectedMetric == plots.first?.metric)
        return Grid(alignment: .leading, horizontalSpacing: TideSpacing.sm, verticalSpacing: TideSpacing.md) {
            if stacked {
                VStack(alignment: .leading, spacing: TideSpacing.xs) {
                    focusLabel
                    range.opacity(inspectingFirst ? 0 : 1)
                }
            } else {
                GridRow {
                    focusLabel.gridCellUnsizedAxes(.horizontal)
                    range
                        .opacity(inspectingFirst ? 0 : 1)
                        .padding(.trailing, medicationOnly ? 0 : axisLabelWidth)
                }
            }
            if medicationOnly {
                row(nil, showMarkers: true, stacked: stacked)
            } else {
                ForEach(plots) { plot in
                    row(plot, showMarkers: plot.id == plots.last?.id, stacked: stacked)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func row(_ plot: JournalMetricPlot?, showMarkers: Bool, stacked: Bool) -> some View {
        let selectedDay = cursor.selectedDay
        let selectedEntry = series[readoutDay]
        let chart = MetricChart(plot: plot, dates: dates, selectedDay: selectedDay,
                                selectedEntry: selectedEntry,
                                medicationEvent: selectedDay.flatMap { medications.event(on: $0) },
                                medicationMarkers: showMarkers ? markers : [], stacked: stacked,
                                axisLabelWidth: axisLabelWidth) { day in
            inspectedMetric = day == nil ? nil : plot?.metric
            cursor.select(day)
        }
        if stacked {
            chart
        } else {
            GridRow {
                MetricChartHeading(metric: plot?.metric, entry: selectedEntry,
                                   isInspecting: selectedDay != nil, stacked: false)
                chart.frame(minWidth: 166, idealWidth: 166, maxWidth: .infinity)
            }
        }
    }

    private var dateStyle: Date.FormatStyle {
        let days = dates.days
        let style: Date.FormatStyle = days.lowerBound.year == days.upperBound.year
            ? .dateTime.month(.abbreviated).day()
            : .dateTime.month(.abbreviated).day().year()
        return style.locale(locale)
    }

    private var focusLabel: some View {
        let label = readoutDay == dates.days.upperBound ? Text("Today") : Text(readoutDay.formatted(dateStyle))
        return label.font(.caption.weight(.semibold)).foregroundStyle(TidePalette.accent)
    }

    private var range: some View {
        let days = dates.days
        return HStack(spacing: TideSpacing.xs) {
            Text(days.lowerBound.formatted(dateStyle))
            Spacer(minLength: 0)
            Text(days.upperBound.formatted(dateStyle))
        }
        .font(.caption)
        .foregroundStyle(TidePalette.secondary)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(days.dateRangeLabel(locale: locale))
    }
}
