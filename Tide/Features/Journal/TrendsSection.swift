import SwiftUI
import TideShared

struct TrendsSection: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var controlsHeight: CGFloat = 0
    @State private var chartStackHeight: CGFloat = 0

    let entries: [CheckIn]
    let today: TideDay
    let viewportHeight: CGFloat
    @Binding var selection: JournalTrendSelection

    private var days: ClosedRange<TideDay> {
        selection.range(through: today, earliest: entries.first?.day)
    }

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
        let range = days
        let series = JournalTrendSeries(entries: entries, days: range)
        let selectedDay = selection.selectedDay
        let selectedEntry = series.entries.first { $0.day == selectedDay }
        let metrics = Metric.allCases.filter(selection.visibleMetrics.contains)

        if series.entries.isEmpty {
            trendStatus("No check-ins in this range.")
        } else if metrics.isEmpty {
            trendStatus("Choose a metric to plot.")
        } else {
            if viewportHeight > 0, controlsHeight + TideSpacing.md + chartStackHeight > viewportHeight {
                chartDates.accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: TideSpacing.md) {
                ForEach(metrics) { metric in
                    MetricChart(metric: metric, days: range, points: series.points(for: metric),
                                selectedDay: selectedDay, selectedEntry: selectedEntry,
                                selection: $selection.selectedDate)
                }
                chartDates
            }
            .onGeometryChange(for: CGFloat?.self) { geometry in
                selectedDay == nil ? geometry.size.height : nil
            } action: { height in
                if let height { chartStackHeight = height }
            }
        }
    }

    private var dateRangeControl: some View {
        ViewThatFits(in: .horizontal) {
            if !typeSize.isAccessibilitySize {
                periodPicker.pickerStyle(.segmented)
                    .frame(minWidth: 180, minHeight: TideSpacing.touchTarget)
            }
            periodPicker.pickerStyle(.menu)
                .frame(minHeight: TideSpacing.touchTarget)
        }
    }

    private var periodPicker: some View {
        Picker("Chart date range", selection: $selection.period) {
            ForEach(JournalTrendSelection.Period.allCases) { Text($0.title).tag($0) }
        }
    }

    private var chartDates: some View {
        let style: Date.FormatStyle = days.lowerBound.year == days.upperBound.year
            ? .dateTime.month(.abbreviated).day()
            : .dateTime.month(.abbreviated).day().year()
        let start = days.lowerBound.formatted(style)
        let end = days.upperBound.formatted(style)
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
        .accessibilityLabel(days.dateRangeLabel)
    }

    private func trendStatus(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(TidePalette.secondary)
    }
}
