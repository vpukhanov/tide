import SwiftUI
import TideShared

struct TrendsSection: View {
    @Environment(\.dynamicTypeSize) private var typeSize

    let entries: [CheckIn]
    let today: TideDay
    @Binding var selection: JournalTrendSelection

    private var days: ClosedRange<TideDay> {
        selection.range(through: today, earliest: entries.first?.day)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.md) {
            TideSectionTitle("Trends")

            if entries.isEmpty {
                trendStatus("Trends appear after your first check-in.")
            } else {
                trendContent
            }
        }
    }

    @ViewBuilder
    private var trendContent: some View {
        let records = entries.filter { days.contains($0.day) }
        let selectedEntry = records.first { $0.day == selection.selectedDay }
        let metrics = Metric.allCases.filter(selection.visibleMetrics.contains)

        dateRangeControl

        if records.isEmpty {
            trendStatus("No check-ins in this range.")
        } else if metrics.isEmpty {
            trendStatus("Choose a metric to plot.")
        } else {
            ForEach(metrics) { metric in
                MetricChart(metric: metric, days: days, records: records,
                            selectedDay: selection.selectedDay, selectedEntry: selectedEntry, selection: $selection.selectedDate)
            }
            if let selectedDay = selection.selectedDay {
                selectionButton(for: selectedDay, hasEntry: selectedEntry != nil)
            } else {
                chartDates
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

    private func selectionButton(for day: TideDay, hasEntry: Bool) -> some View {
        Button {
            selection.selectedDate = nil
        } label: {
            HStack(spacing: TideSpacing.sm) {
                VStack(alignment: .leading, spacing: TideSpacing.xs) {
                    Text(day.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))
                        .fontWeight(.semibold)
                    if !hasEntry {
                        Text("No check-in")
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "xmark.circle")
                    .accessibilityHidden(true)
            }
            .frame(minHeight: TideSpacing.touchTarget)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .font(.subheadline)
        .foregroundStyle(TidePalette.accent)
        .accessibilityHint("Clears chart selection.")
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
