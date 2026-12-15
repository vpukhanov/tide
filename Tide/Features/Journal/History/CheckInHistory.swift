import SwiftUI
import TideShared

struct CheckInHistory: View {
    let entries: [CheckIn]
    let medications: MedicationTimeline
    let today: TideDay
    let selection: JournalDaySelection
    let open: (TideDay) -> Void
    let confirmDeletion: (TideDay) -> Void
    let chooseMonth: () -> Void
    let inset: CGFloat

    var body: some View {
        let month = CheckInHistoryMonth(entries: entries, today: today, anchor: selection.historyMonth)
        let insets = EdgeInsets(top: 0, leading: inset, bottom: 0, trailing: inset)

        Section {
            if month.rows.isEmpty {
                Text("No check-ins this month.")
                    .font(.subheadline)
                    .foregroundStyle(TidePalette.secondary)
                    .listRowInsets(insets)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            } else {
                ForEach(month.rows) { row in
                    let selected = row.day == selection.selectedDay
                    CheckInHistoryRow(row: row, medicationEvent: medications.event(on: row.day), isSelected: selected,
                                      open: { open(row.day) }, confirmDeletion: { confirmDeletion(row.day) })
                        .listRowInsets(insets)
                        .listRowBackground(selected ? TidePalette.accent.opacity(0.08) : Color.clear)
                        .listRowSeparatorTint(TidePalette.stroke)
                }
            }
        } header: {
            historyHeader(month)
                .textCase(nil)
                .buttonStyle(.plain)
                .listRowInsets(insets)
        }
    }

    private func historyHeader(_ month: CheckInHistoryMonth) -> some View {
        let title = TideSectionTitle("Check-ins")
        let navigation = CheckInHistoryMonthNavigation(month: month, selectMonth: selection.browseHistory,
                                                       chooseMonth: chooseMonth)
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
}

#Preview("Check-in history") {
    let calendar = TideDay.calendar
    let date = calendar.date(from: DateComponents(year: 2026, month: 11, day: 27))!
    let today = TideDay(date, in: calendar.timeZone)
    let entries = [1, 2, 3, 4, 5].map { mood in
        CheckIn(day: today.adding(mood - 6), mood: mood, energy: 4, irritability: 2,
                restedness: 3, sleep: 405, revision: 1)
    }
    List {
        CheckInHistory(entries: entries, medications: MedicationTimeline(entries: entries), today: today.adding(1),
                       selection: JournalDaySelection(selectedDay: today.adding(-1)), open: { _ in },
                       confirmDeletion: { _ in }, chooseMonth: {}, inset: TideSpacing.lg)
    }
    .listStyle(.plain)
    .scrollContentBackground(.hidden)
    .background(TideBackdrop())
}

#Preview("Narrow history") {
    let date = TideDay.calendar.date(from: DateComponents(year: 2026, month: 11, day: 27))!
    let today = TideDay(date, in: .gmt)
    let entries = [
        CheckIn(day: today.adding(-3), medications: [], revision: 1),
        CheckIn(day: today.adding(-1), mood: 1, sleep: 425, revision: 1),
        CheckIn(day: today, energy: 4, medications: [], revision: 1),
        CheckIn(day: today.adding(1), restedness: 3, revision: 1)
    ]
    List {
        CheckInHistory(entries: entries, medications: MedicationTimeline(entries: entries), today: today,
                       selection: JournalDaySelection(), open: { _ in }, confirmDeletion: { _ in },
                       chooseMonth: {}, inset: 0)
    }
    .listStyle(.plain)
    .scrollContentBackground(.hidden)
    .background(TideBackdrop())
    .frame(width: 220)
}
