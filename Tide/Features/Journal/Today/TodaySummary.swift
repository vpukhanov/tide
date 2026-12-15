import SwiftUI
import TideShared

struct TodaySummary: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .body) private var editSize = 32.0
    @ScaledMetric(relativeTo: .title) private var summaryWidth = 204.0

    let day: TideDay
    let entry: CheckIn?
    let action: () -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            if !typeSize.isAccessibilitySize {
                illustratedSummary(size: 98)
                illustratedSummary(size: 62)
            }
            summary
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func illustratedSummary(size: CGFloat) -> some View {
        HStack(spacing: TideSpacing.md) {
            illustration(size: size)
            summary.frame(minWidth: summaryWidth, idealWidth: summaryWidth, maxWidth: .infinity, alignment: .leading)
        }
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: TideSpacing.xs) {
            dateHeader
            if let entry {
                savedEntry(entry)
            } else {
                Text("How are you feeling today?")
                    .font(.title3.bold())
                    .foregroundStyle(TidePalette.ink)
                Button(action: action) {
                    Label("Check In", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, TideSpacing.lg)
                        .padding(.vertical, TideSpacing.sm)
                        .foregroundStyle(TidePalette.onAccent)
                        .background(TidePalette.accent, in: .capsule)
                        .frame(minHeight: TideSpacing.touchTarget)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Check in today")
                .accessibilityIdentifier("today-check-in")
            }
        }
    }

    private var dateHeader: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text("Today")
                .fontWeight(.semibold)
                .foregroundStyle(TidePalette.ink)
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: "·").accessibilityHidden(true)
            Text(day.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().locale(locale)))
        }
        .font(.subheadline)
        .foregroundStyle(TidePalette.secondary)
        .accessibilityElement(children: .combine)
    }

    private func savedEntry(_ entry: CheckIn) -> some View {
        let measurements = entry.journalSummary
        return Button(action: action) {
            HStack(spacing: TideSpacing.sm) {
                VStack(alignment: .leading, spacing: TideSpacing.xs) {
                    Group {
                        if let first = measurements.first {
                            summaryLabel(first)
                        } else {
                            Text("Medication list")
                        }
                    }
                    .font(.title.bold())
                    .foregroundStyle(TidePalette.ink)

                    if measurements.count > 1, let second = measurements.last {
                        HStack(spacing: 6) {
                            Image(systemName: second.metric.symbolName)
                                .font(.footnote)
                                .foregroundStyle(second.metric.color)
                            summaryLabel(second)
                        }
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(TidePalette.secondary)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "pencil")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(TidePalette.accent)
                    .frame(width: editSize, height: editSize)
                    .background(TidePalette.accent.opacity(0.10), in: .circle)
            }
            .frame(minHeight: TideSpacing.touchTarget)
            .multilineTextAlignment(.leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Edit today’s check-in")
        .accessibilityValue(accessibilitySummary(entry))
        .accessibilityIdentifier("today-check-in")
    }

    private func accessibilitySummary(_ entry: CheckIn) -> Text {
        var values = entry.journalMeasurements.map { measurement in
            String(localized: "\(measurement.metric.title): \(measurement.formattedValue)", locale: locale)
        }
        if entry.medications != nil { values.append(String(localized: "Medication list", locale: locale)) }
        return Text(verbatim: values.formatted(.list(type: .and).locale(locale)))
    }

    private func summaryLabel(_ measurement: JournalMeasurement) -> Text {
        switch measurement.metric {
        case .mood: Text(measurement.formattedValue)
        case .sleep: Text("\(measurement.formattedValue) sleep")
        default: measurement.titledValue
        }
    }

    @ViewBuilder
    private func illustration(size: CGFloat) -> some View {
        if let entry, entry.mood == nil {
            let metric = entry.journalSummary.first?.metric
            Image(systemName: metric?.symbolName ?? "pill.fill")
                .font(.largeTitle)
                .foregroundStyle((metric?.color ?? TidePalette.accent).gradient)
                .frame(width: size, height: size)
                .background((metric?.color ?? TidePalette.accent).opacity(0.09), in: .circle)
                .accessibilityHidden(true)
        } else {
            MoodBloom(level: entry?.mood, animates: true)
                .frame(width: size, height: size)
        }
    }
}

#Preview("Today before check-in") {
    TodaySummary(day: .today, entry: nil, action: {})
        .frame(width: 350)
        .background(TideBackdrop())
}

#Preview("Today after check-in in a narrow column") {
    let day = TideDay.today
    let entry = CheckIn(day: day, mood: 4, energy: 4, irritability: 2, restedness: 3, sleep: 405, revision: 1)
    TodaySummary(day: day, entry: entry, action: {})
        .frame(width: 220)
        .background(TideBackdrop())
}
