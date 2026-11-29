import SwiftUI
import TideShared

struct CheckInHistory: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .caption) private var minimumCardWidth: CGFloat = 128

    let entries: [CheckIn]
    let medications: MedicationTimeline
    let today: TideDay
    let selection: JournalDaySelection
    let open: (TideDay) -> Void
    let confirmDeletion: (TideDay) -> Void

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
        let navigation = CheckInHistoryMonthNavigation(month: month, selectMonth: { selection.historyMonth = $0 })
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

    @ViewBuilder
    private func card(_ row: CheckInHistoryMonth.Row, selectedDay: TideDay?) -> some View {
        let card = CheckInHistoryCard(day: row.day, entry: row.entry, medicationEvent: medications.event(on: row.day),
                                      isSelected: row.day == selectedDay,
                                      isReadOnly: row.isReadOnly) {
            open(row.day)
        }
        if let entry = row.entry {
            let title: LocalizedStringResource = entry.answers.isEmpty && entry.medications != nil
                ? "Delete medication entry" : "Delete check-in"
            card
                .contextMenu {
                    Button(role: .destructive) {
                        confirmDeletion(row.day)
                    } label: {
                        Label { Text(title) } icon: { Image(systemName: "trash") }
                    }
                }
                .accessibilityAction(named: Text(title)) { confirmDeletion(row.day) }
        } else {
            card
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
        CheckInHistory(entries: entries, medications: MedicationTimeline(entries: entries), today: today.adding(1),
                       selection: JournalDaySelection(selectedDay: today.adding(-1)), open: { _ in },
                       confirmDeletion: { _ in })
            .padding(.horizontal, TideSpacing.gutter)
    }
    .background(TidePalette.paper)
}
