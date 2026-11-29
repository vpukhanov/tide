import SwiftUI
import TideShared

struct CheckInHistory: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .caption) private var minimumCardWidth: CGFloat = 128

    let entries: [CheckIn]
    let today: TideDay
    let selection: JournalDaySelection
    let open: (TideDay) -> Void

    var body: some View {
        let month = CheckInHistoryMonth(entries: entries, today: today, anchor: selection.historyMonth)
        let selectedDay = selection.selectedDay

        LazyVStack(alignment: .leading, spacing: 0) {
            historyHeader(month)
                .padding(.bottom, TideSpacing.sm)
            historyCards(month.rows, selectedDay: selectedDay)
        }
    }

    private func historyHeader(_ month: CheckInHistoryMonth) -> some View {
        let title = TideSectionTitle("Check-ins")
        let navigation = monthNavigation(month)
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

    private func monthNavigation(_ month: CheckInHistoryMonth) -> some View {
        let canChangeMonth = month.previousMonth != nil || month.nextMonth != nil
        return HStack(spacing: 0) {
            if canChangeMonth {
                monthButton("Previous month", symbol: "chevron.backward", destination: month.previousMonth, in: month)
            }
            Text(month.displayedMonth.formatted(.dateTime.month(.abbreviated).year()))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(TidePalette.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: TideSpacing.touchTarget)
                .accessibilityLabel(month.displayedMonth.formatted(.dateTime.month(.wide).year()))
            if canChangeMonth {
                monthButton("Next month", symbol: "chevron.forward", destination: month.nextMonth, in: month)
            }
        }
    }

    private func monthButton(_ label: LocalizedStringKey, symbol: String, destination: TideDay?,
                             in month: CheckInHistoryMonth) -> some View {
        Button {
            guard let destination else { return }
            selection.historyMonth = month.anchor(for: destination)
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
        .disabled(destination == nil)
        .opacity(destination == nil ? 0.4 : 1)
        .accessibilityLabel(label)
    }

    @ViewBuilder
    private func historyCards(_ rows: [CheckInHistoryMonth.Row], selectedDay: TideDay?) -> some View {
        if rows.isEmpty {
            Text("No check-ins this month.")
                .font(.subheadline)
                .foregroundStyle(TidePalette.secondary)
        } else if typeSize.isAccessibilitySize {
            historyList(rows, selectedDay: selectedDay)
        } else {
            ViewThatFits(in: .horizontal) {
                LazyVGrid(columns: historyColumns, alignment: .leading, spacing: TideSpacing.sm) {
                    ForEach(rows) { row in
                        card(row, selectedDay: selectedDay)
                    }
                }
                .frame(minWidth: 2 * minimumCardWidth + TideSpacing.sm)

                historyList(rows, selectedDay: selectedDay)
            }
        }
    }

    private var historyColumns: [GridItem] {
        let column = GridItem(.flexible(minimum: minimumCardWidth), spacing: TideSpacing.sm, alignment: .topLeading)
        return [column, column]
    }

    private func historyList(_ rows: [CheckInHistoryMonth.Row], selectedDay: TideDay?) -> some View {
        LazyVStack(spacing: TideSpacing.sm) {
            ForEach(rows) { row in
                card(row, selectedDay: selectedDay)
            }
        }
    }

    private func card(_ row: CheckInHistoryMonth.Row, selectedDay: TideDay?) -> some View {
        CheckInHistoryCard(day: row.day, entry: row.entry, isSelected: row.day == selectedDay,
                           isReadOnly: row.isReadOnly) {
            open(row.day)
        }
    }
}

#Preview("Check-in history") {
    let calendar = TideDay.calendar
    let date = calendar.date(from: DateComponents(year: 2026, month: 11, day: 27))!
    let today = TideDay(date, in: calendar.timeZone)
    let entries = [1, 2, 3, 4, 5].map { mood in
        CheckIn(day: today.adding(mood - 6), mood: mood, energy: 4, irritability: 2,
                restedness: 3, sleep: 405, revision: 1)
    }
    ScrollView {
        CheckInHistory(entries: entries, today: today.adding(1),
                       selection: JournalDaySelection(selectedDay: today.adding(-1)), open: { _ in })
            .padding(.horizontal, TideSpacing.gutter)
    }
    .background(TidePalette.paper)
}
