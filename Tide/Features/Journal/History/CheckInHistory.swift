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

    var body: some View {
        let month = CheckInHistoryMonth(entries: entries, today: today, anchor: selection.historyMonth)

        LazyVStack(alignment: .leading, spacing: 0) {
            historyHeader(month)
                .padding(.bottom, TideSpacing.sm)
            CheckInHistoryCards(rows: month.rows, medications: medications, selection: selection,
                                open: open, confirmDeletion: confirmDeletion)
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
    ScrollView {
        CheckInHistory(entries: entries, medications: MedicationTimeline(entries: entries), today: today.adding(1),
                       selection: JournalDaySelection(selectedDay: today.adding(-1)), open: { _ in },
                       confirmDeletion: { _ in }, chooseMonth: {})
            .padding(.horizontal, TideSpacing.gutter)
    }
    .background(TidePalette.paper)
}
