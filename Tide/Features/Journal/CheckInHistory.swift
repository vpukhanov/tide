import SwiftUI
import TideShared

struct CheckInHistory: View {
    let entries: [CheckIn]
    let today: TideDay
    let selectedDay: TideDay?
    @Binding var monthAnchor: TideDay?
    let open: (TideDay) -> Void

    private let calendar = TideDay.calendar

    var body: some View {
        let first = entries.first?.day
        let last = entries.last?.day
        let months = month(containing: min(first ?? today, today)).start...month(containing: max(last ?? today, today)).start
        let requestedMonth = month(containing: monthAnchor ?? today).start
        let displayedMonth = min(max(requestedMonth, months.lowerBound), months.upperBound)

        return LazyVStack(alignment: .leading, spacing: 0) {
            historyHeader(months: months, displayedMonth: displayedMonth)
                .padding(.bottom, TideSpacing.sm)
            if let first, let last {
                historyRows(in: displayedMonth, first: first, last: last)
            } else {
                historyStatus("No check-ins yet.")
            }
        }
    }

    private func historyHeader(months: ClosedRange<Date>, displayedMonth: Date) -> some View {
        let title = TideSectionTitle("Check-ins")
        let navigation = monthNavigation(in: months, displayedMonth: displayedMonth)
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: TideSpacing.sm) {
                title.fixedSize(horizontal: true, vertical: false)
                Spacer(minLength: 0)
                navigation.fixedSize(horizontal: true, vertical: false)
            }
            VStack(alignment: .leading, spacing: 0) {
                title
                navigation
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
    }

    private func monthNavigation(in months: ClosedRange<Date>, displayedMonth: Date) -> some View {
        let previous = displayedMonth > months.lowerBound
            ? calendar.date(byAdding: .month, value: -1, to: displayedMonth) : nil
        let next = displayedMonth < months.upperBound
            ? calendar.date(byAdding: .month, value: 1, to: displayedMonth) : nil
        let monthDay = day(displayedMonth)

        return HStack(spacing: 0) {
            monthButton("Previous month", symbol: "chevron.backward", destination: previous)
            Text(monthDay.formatted(.dateTime.month(.abbreviated).year()))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(TidePalette.ink)
                .multilineTextAlignment(.center)
                .frame(minHeight: TideSpacing.touchTarget)
                .accessibilityLabel(monthDay.formatted(.dateTime.month(.wide).year()))
            monthButton("Next month", symbol: "chevron.forward", destination: next)
        }
    }

    @ViewBuilder
    private func monthButton(_ label: LocalizedStringKey, symbol: String, destination: Date?) -> some View {
        if let destination {
            Button {
                monthAnchor = destination == month(containing: today).start ? nil : day(destination)
            } label: {
                Image(systemName: symbol)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(TidePalette.accent)
                    .frame(width: 32, height: 32)
                    .background(TidePalette.accent.opacity(0.12), in: .circle)
                    .overlay {
                        Circle().strokeBorder(TidePalette.accent.opacity(0.18), lineWidth: 1)
                    }
                    .frame(minWidth: TideSpacing.touchTarget, minHeight: TideSpacing.touchTarget)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
        }
    }

    @ViewBuilder
    private func historyRows(in displayedMonth: Date, first: TideDay, last: TideDay) -> some View {
        let interval = month(containing: day(displayedMonth))
        let start = max(first, day(interval.start))
        let end = min(max(today, last), day(interval.end).adding(-1))
        let monthEntries = entries.lazy.drop { $0.day < start }.prefix { $0.day <= end }
        let entriesByDay = Dictionary(uniqueKeysWithValues: monthEntries.map { ($0.day, $0) })
        let days = start <= end ? (0...start.distance(to: end)).map { end.adding(-$0) } : []
        let visibleDays = days.filter { $0 < today || entriesByDay[$0] != nil }

        if visibleDays.isEmpty {
            historyStatus("No check-ins this month.")
        } else {
            ForEach(visibleDays, id: \.self) { day in
                TideDivider()
                checkInRow(day, entry: entriesByDay[day])
            }
        }
    }

    private func month(containing day: TideDay) -> DateInterval {
        calendar.dateInterval(of: .month, for: day.chartDate)!
    }

    private func day(_ date: Date) -> TideDay {
        TideDay(date, in: calendar.timeZone)
    }

    private func historyStatus(_ message: LocalizedStringKey) -> some View {
        Text(message)
            .font(.subheadline)
            .foregroundStyle(TidePalette.secondary)
    }

    private func checkInRow(_ day: TideDay, entry: CheckIn?) -> some View {
        let isSelected = day == selectedDay
        return Button {
            open(day)
        } label: {
            HStack(spacing: TideSpacing.md) {
                VStack(alignment: .leading, spacing: TideSpacing.xs) {
                    Text(day.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().year()))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(isSelected ? TidePalette.accent : TidePalette.ink)
                    Group {
                        if let entry {
                            Text("\(Metric.mood.display(Double(entry.mood))) · \(Metric.duration(entry.sleep)) sleep")
                        } else {
                            Text("Missing check-in")
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(TidePalette.secondary)
                }
                Spacer(minLength: 0)
                Group {
                    if entry == nil {
                        Image(systemName: "plus.circle")
                            .font(.body.weight(.medium))
                            .foregroundStyle(TidePalette.accent)
                    } else {
                        Image(systemName: "chevron.forward")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(TidePalette.secondary)
                    }
                }
                .accessibilityHidden(true)
            }
            .padding(.vertical, TideSpacing.md)
            .frame(minHeight: TideSpacing.touchTarget)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityHint(entry == nil ? "Creates a check-in for this day." : "Opens this check-in.")
    }
}
