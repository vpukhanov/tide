import SwiftUI
import TideShared

struct TodaySummary: View {
    @ScaledMetric(relativeTo: .title) private var titleSize = 32.0

    let day: TideDay
    let entry: CheckIn?
    let action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: TideSpacing.xl)

        VStack(alignment: .leading, spacing: TideSpacing.lg) {
            dateHeader
            status

            if let entry {
                HStack(spacing: TideSpacing.sm) {
                    summary(for: entry)
                    Spacer(minLength: 0)
                    editButton
                }
            } else {
                checkInButton
            }
        }
        .padding(TideSpacing.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            shape.fill(TidePalette.sea.gradient)
            shape.fill(RadialGradient(colors: [TidePalette.foam.opacity(0.17), .clear],
                                      center: .topTrailing, startRadius: 0, endRadius: 320))
        }
    }

    private var dateHeader: some View {
        let today = Text("Today").fontWeight(.semibold).foregroundStyle(.white)
        let date = Text(day.formatted(.dateTime.weekday(.wide).month(.wide).day()))
            .foregroundStyle(TidePalette.foam)

        return ViewThatFits(in: .horizontal) {
            HStack(spacing: TideSpacing.sm) {
                today
                Spacer(minLength: 0)
                date
            }
            VStack(alignment: .leading, spacing: TideSpacing.xs) {
                today
                date
            }
        }
        .font(.subheadline)
    }

    private var status: some View {
        VStack(alignment: .leading, spacing: TideSpacing.sm) {
            Text(entry == nil ? "How are you feeling today?" : "Check-in complete")
                .font(.system(size: titleSize, design: .serif))
                .foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)
            Text(entry == nil
                 ? "Take a moment to reflect on your sleep, mood, and energy."
                 : "Come back tomorrow for your next check-in.")
                .font(.subheadline)
                .foregroundStyle(TidePalette.foam)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func summary(for entry: CheckIn) -> some View {
        let mood = Metric.mood.display(Double(entry.mood))
        let sleep = Metric.duration(entry.sleep)
        return ViewThatFits(in: .horizontal) {
            Text("\(mood) · \(sleep) sleep")
            VStack(alignment: .leading, spacing: TideSpacing.xs) {
                Text(mood)
                Text("\(sleep) sleep")
            }
        }
        .font(.subheadline.weight(.medium))
        .foregroundStyle(.white)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }

    private var checkInButton: some View {
        Button(action: action) {
            Label("Check In", systemImage: "plus")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(TidePalette.sea)
                .padding(.horizontal, TideSpacing.lg)
                .frame(minHeight: TideSpacing.touchTarget)
                .background(TidePalette.foam, in: .capsule)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Check in today")
        .accessibilityIdentifier("today-check-in")
    }

    private var editButton: some View {
        Button(action: action) {
            Label("Edit today’s check-in", systemImage: "pencil")
                .labelStyle(.iconOnly)
                .font(.body.weight(.semibold))
                .foregroundStyle(TidePalette.foam)
                .padding(TideSpacing.sm)
                .frame(minWidth: TideSpacing.touchTarget, minHeight: TideSpacing.touchTarget)
                .background { Circle().strokeBorder(TidePalette.foam.opacity(0.28)) }
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("today-check-in")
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
