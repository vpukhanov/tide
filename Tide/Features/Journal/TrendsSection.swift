import SwiftUI
import TideShared

struct TrendsSection: View {
    @Environment(\.dynamicTypeSize) private var typeSize

    let entries: [CheckIn]
    let today: TideDay
    let openSettings: () -> Void
    @Binding var selection: JournalTrendSelection

    private var days: ClosedRange<TideDay> {
        selection.range(through: today, earliest: entries.first?.day)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.md) {
            HStack(spacing: TideSpacing.sm) {
                TideSectionTitle("Trends")
                Spacer(minLength: 0)
                Button(action: openSettings) {
                    Label("Settings", systemImage: "gearshape")
                        .labelStyle(.iconOnly)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(TidePalette.accent)
                        .padding(TideSpacing.sm)
                        .background(TidePalette.accent.opacity(0.12), in: .circle)
                        .frame(minWidth: TideSpacing.touchTarget, minHeight: TideSpacing.touchTarget, alignment: .trailing)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }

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

        trendControls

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

    private var trendControls: some View {
        ViewThatFits(in: .horizontal) {
            if !typeSize.isAccessibilitySize {
                HStack(spacing: TideSpacing.lg) {
                    periodPicker.pickerStyle(.segmented)
                        .frame(minWidth: 180, minHeight: TideSpacing.touchTarget)
                    metricPicker.fixedSize(horizontal: true, vertical: false)
                }
            }
            HStack(spacing: 0) {
                periodMenu.fixedSize(horizontal: true, vertical: false)
                Spacer(minLength: TideSpacing.lg)
                metricPicker.fixedSize(horizontal: true, vertical: false)
            }
            VStack(alignment: .leading, spacing: 0) {
                periodMenu
                metricPicker
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
    }

    private var periodMenu: some View {
        periodPicker.pickerStyle(.menu)
            .frame(minHeight: TideSpacing.touchTarget)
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
            ForEach(JournalTrendSelection.Period.allCases) { Text($0.rawValue).tag($0) }
        }
    }

    private var metricPicker: some View {
        Menu {
            ForEach(Metric.allCases) { metric in
                Toggle(metric.title, isOn: Binding(
                    get: { selection.visibleMetrics.contains(metric) },
                    set: { isVisible in
                        if isVisible {
                            selection.visibleMetrics.insert(metric)
                        } else {
                            selection.visibleMetrics.remove(metric)
                        }
                    }
                ))
                .menuActionDismissBehavior(.disabled)
            }
        } label: {
            Label("Metrics", systemImage: "line.3.horizontal.decrease")
                .font(.subheadline.weight(.semibold))
                .frame(minHeight: TideSpacing.touchTarget)
                .contentShape(.rect)
        }
        .accessibilityIdentifier("trend-metrics")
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

    private func trendStatus(_ text: String) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(TidePalette.secondary)
    }
}
