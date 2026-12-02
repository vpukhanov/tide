import SwiftUI
import TideShared

struct TrendsSection: View {
    @Environment(\.dynamicTypeSize) private var typeSize

    let entries: [CheckIn]
    let medications: MedicationTimeline
    let today: TideDay
    let viewportHeight: CGFloat
    let visibleMetrics: Set<Metric>
    let cursor: JournalDaySelection
    @Binding var period: JournalTrendPeriod

    @State private var controlsHeight: CGFloat = 0

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.md) {
            VStack(alignment: .leading, spacing: TideSpacing.md) {
                TideSectionTitle("Trends")
                dateRangeControl
            }
            .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { height in
                controlsHeight = height
            }
            trendContent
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
                        medications: medications, markers: markers, cursor: cursor,
                        viewportHeight: viewportHeight, controlsHeight: controlsHeight)
        }
    }

    private var dateRangeControl: some View {
        Group {
            if typeSize.isAccessibilitySize {
                dateRangeMenu
            } else {
                ViewThatFits(in: .horizontal) {
                    periodPicker.pickerStyle(.segmented)
                        .frame(minWidth: 180, minHeight: TideSpacing.touchTarget)
                    dateRangeMenu
                }
            }
        }
    }

    private var dateRangeMenu: some View {
        periodPicker.pickerStyle(.menu)
            .frame(minHeight: TideSpacing.touchTarget)
    }

    private var periodPicker: some View {
        Picker("Chart date range", selection: $period) {
            ForEach(JournalTrendPeriod.allCases) { Text($0.title).tag($0) }
        }
    }

    private func trendStatus(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(TidePalette.secondary)
    }
}

private struct TrendCharts: View {
    @Environment(\.locale) private var locale

    let series: JournalTrendSeries
    let dates: JournalChartDates
    let visibleMetrics: Set<Metric>
    let medications: MedicationTimeline
    let markers: [MedicationChange]
    let cursor: JournalDaySelection
    let viewportHeight: CGFloat
    let controlsHeight: CGFloat

    @State private var chartStackHeight: CGFloat = 0

    var body: some View {
        let selectedDay = cursor.selectedDay
        let selectedEntry = selectedDay.flatMap { series[$0] }
        let medicationEvent = selectedDay.flatMap { medications.event(on: $0) }
        let plots = series.plots.filter { visibleMetrics.contains($0.metric) }
        if viewportHeight > 0, controlsHeight + TideSpacing.md + chartStackHeight > viewportHeight {
            chartDates.accessibilityHidden(true)
        }
        VStack(alignment: .leading, spacing: TideSpacing.md) {
            if !markers.isEmpty, !plots.contains(where: { !$0.points.isEmpty }) {
                MetricChart(plot: nil, dates: dates, selectedDay: selectedDay, selectedEntry: selectedEntry,
                            medicationEvent: medicationEvent, medicationMarkers: markers, selectDay: cursor.select)
            } else {
                ForEach(plots) { plot in
                    MetricChart(plot: plot, dates: dates, selectedDay: selectedDay, selectedEntry: selectedEntry,
                                medicationEvent: medicationEvent, medicationMarkers: plot.id == plots.last?.id ? markers : [],
                                selectDay: cursor.select)
                }
            }
            chartDates
        }
        .onGeometryChange(for: CGFloat?.self) { geometry in
            selectedDay == nil ? geometry.size.height : nil
        } action: { height in
            if let height { chartStackHeight = height }
        }
    }

    private var chartDates: some View {
        let days = dates.days
        let style: Date.FormatStyle = days.lowerBound.year == days.upperBound.year
            ? .dateTime.month(.abbreviated).day()
            : .dateTime.month(.abbreviated).day().year()
        let start = days.lowerBound.formatted(style.locale(locale))
        let end = days.upperBound.formatted(style.locale(locale))
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: TideSpacing.sm) {
                Text(start).fixedSize()
                Spacer(minLength: 0)
                Text(end).fixedSize()
            }
            VStack(alignment: .leading, spacing: TideSpacing.xs) {
                Text(start)
                Text(end)
            }
        }
        .font(.caption)
        .foregroundStyle(TidePalette.secondary)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(days.dateRangeLabel(locale: locale))
    }
}
