import SwiftUI
import TideShared

struct TodaySummary: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .title) private var titleSize = 32.0

    let day: TideDay
    let entry: CheckIn?
    var isFirstCheckIn = false
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.lg) {
            dateHeader
            if let entry {
                savedEntry(entry)
                savedActions
            } else {
                invitation
                checkInButton
            }
        }
        .padding(.vertical, TideSpacing.xl)
        .padding(.horizontal, typeSize.isAccessibilitySize ? TideSpacing.lg : TideSpacing.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { cardBackground }
    }

    private var dateHeader: some View {
        let today = Text("Today").fontWeight(.semibold).foregroundStyle(.white)
        let date = Text(day.formatted(.dateTime.weekday(.wide).month(.wide).day()))
            .foregroundStyle(TidePalette.foam)

        return ViewThatFits(in: .horizontal) {
            HStack(spacing: TideSpacing.sm) {
                today.fixedSize()
                Spacer(minLength: 0)
                date.fixedSize()
            }
            VStack(alignment: .leading, spacing: TideSpacing.xs) {
                today
                date
            }
        }
        .font(.subheadline)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var invitation: some View {
        VStack(alignment: .leading, spacing: TideSpacing.sm) {
            heading(Text("How are you feeling today?"))
            Text(isFirstCheckIn
                 ? "Answer any questions you’d like about your day."
                 : "Take a moment to reflect on your sleep, mood, and energy.")
                .font(.subheadline)
                .foregroundStyle(TidePalette.foam)
        }
    }

    private func savedEntry(_ entry: CheckIn) -> some View {
        let measurements = entry.journalSummary
        return VStack(alignment: .leading, spacing: TideSpacing.xs) {
            if let first = measurements.first {
                heading(summaryLabel(first))
            } else if entry.medications != nil {
                heading(Text("Medication list"))
            }
            if measurements.count > 1, let second = measurements.last {
                summaryLabel(second)
                    .font(.subheadline)
                    .foregroundStyle(TidePalette.foam)
            }
        }
    }

    private func summaryLabel(_ measurement: JournalMeasurement) -> Text {
        switch measurement.metric {
        case .mood: Text(measurement.formattedValue)
        case .sleep: Text("\(measurement.formattedValue) sleep")
        default: measurement.titledValue
        }
    }

    private func heading(_ title: Text) -> some View {
        title
            .font(typeSize.isAccessibilitySize ? .system(.title2, design: .serif) : .system(size: titleSize, design: .serif))
            .foregroundStyle(.white)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }

    private var savedActions: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: TideSpacing.sm) {
                savedStatus.fixedSize()
                Spacer(minLength: 0)
                editButton.fixedSize()
            }
            VStack(alignment: .leading, spacing: TideSpacing.sm) {
                savedStatus
                editButton
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var savedStatus: some View {
        Label("Saved", systemImage: "checkmark")
            .font(.footnote)
            .foregroundStyle(TidePalette.foam)
    }

    private var checkInButton: some View {
        Button(action: action) {
            actionLabel(isFirstCheckIn ? "Start my first check-in" : "Check In", symbol: "plus")
                .foregroundStyle(TidePalette.sea)
                .background(TidePalette.foam, in: .capsule)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(isFirstCheckIn ? "Start my first check-in" : "Check in today"))
        .accessibilityIdentifier(isFirstCheckIn ? "first-check-in" : "today-check-in")
    }

    private var editButton: some View {
        Button(action: action) {
            actionLabel("Edit", symbol: "pencil")
                .foregroundStyle(TidePalette.foam)
                .background { Capsule().strokeBorder(TidePalette.foam.opacity(0.28)) }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Edit today’s check-in")
        .accessibilityIdentifier("today-check-in")
    }

    private func actionLabel(_ title: LocalizedStringKey, symbol: String) -> some View {
        Label(title, systemImage: symbol)
            .font(.subheadline.weight(.semibold))
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, TideSpacing.lg)
            .padding(.vertical, TideSpacing.sm)
            .frame(minHeight: TideSpacing.touchTarget)
            .contentShape(.capsule)
    }

    private var cardBackground: some View {
        let shape = RoundedRectangle(cornerRadius: TideSpacing.xl)
        return shape.fill(TidePalette.sea.gradient)
            .overlay {
                shape.fill(RadialGradient(colors: [TidePalette.foam.opacity(0.17), .clear],
                                          center: .topTrailing, startRadius: 0, endRadius: 320))
            }
    }
}

#Preview("Today before check-in") {
    TodaySummary(day: .today, entry: nil, action: {})
        .frame(width: 350)
}

#Preview("Today after check-in in a narrow column") {
    let day = TideDay.today
    let entry = CheckIn(day: day, mood: 4, energy: 4, irritability: 2, restedness: 3, sleep: 405, revision: 1)
    TodaySummary(day: day, entry: entry, action: {})
        .frame(width: 220)
}
