import SwiftUI
import TideShared

struct JournalView: View {
    let entries: [CheckIn]
    let today: TideDay
    let todayEntry: CheckIn?
    let notes: JournalNotes
    let cursor: JournalDaySelection
    let dismissNote: () -> Void
    let checkIn: () -> Void
    let openCheckIn: (TideDay) -> Void
    let deleteCheckIn: (TideDay, CheckInStore.DeleteContents) throws -> Void
    let chooseHistoryMonth: () -> Void
    let openSettings: () -> Void

    @State private var period = JournalTrendPeriod.month
    @State private var visibleMetrics = Set(Metric.allCases)
    @State private var preserveSelectionOnPeriodChange = false
    @State private var deletion: Deletion?
    @State private var deletionFailed = false

    private struct Deletion {
        let day: TideDay
        let contents: CheckInStore.DeleteContents
        let preservesMedication: Bool

        var title: LocalizedStringResource {
            switch contents {
            case .checkIn: "Delete check-in?"
            case .medications: "Delete medication entry?"
            }
        }

        var message: LocalizedStringResource {
            switch contents {
            case .checkIn:
                preservesMedication
                    ? "This removes the check-in answers from Tide on all your synced devices. The medication entry stays."
                    : "This removes the check-in from Tide on all your synced devices."
            case .medications:
                "This removes the medication entry from Tide on all your synced devices."
            }
        }
    }

    var body: some View {
        Group {
            if entries.isEmpty {
                EmptyJournalView(today: today, startCheckIn: checkIn)
            } else {
                JournalContent(entries: entries, today: today, todayEntry: todayEntry, notes: notes,
                               medications: MedicationTimeline(entries: entries),
                               checkIn: checkIn, openCheckIn: openCheckIn, confirmDeletion: confirmDeletion,
                               chooseHistoryMonth: chooseHistoryMonth,
                               dismissNote: dismissNote,
                               showEarlierStretch: showEarlierStretch,
                               visibleMetrics: $visibleMetrics,
                               cursor: cursor, period: $period)
            }
        }
        .background { TideBackdrop() }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Label {
                    Text(verbatim: "Tide")
                        .foregroundStyle(TidePalette.ink)
                } icon: {
                    Image(systemName: "water.waves")
                        .foregroundStyle(TidePalette.accent.gradient)
                }
                .labelStyle(.titleAndIcon)
                .font(.title2.bold())
                .fixedSize()
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Tide Journal")
                .accessibilityAddTraits(.isHeader)
            }
            .sharedBackgroundVisibility(.hidden)
            ToolbarItem(placement: .topBarTrailing) {
                Button("Settings", systemImage: "gearshape", action: openSettings)
            }
        }
        .onChange(of: period) {
            if preserveSelectionOnPeriodChange {
                preserveSelectionOnPeriodChange = false
            } else {
                cursor.select(nil)
            }
        }
        .onChange(of: today) { cursor.select(nil) }
        .alert(deletion?.title ?? "Delete check-in?", item: $deletion) { request in
            Button("Delete", role: .destructive) { delete(request) }
            Button("Cancel", role: .cancel) {}
        } message: { request in
            Text(request.message)
        }
        .alert("Check-in couldn’t be deleted", isPresented: $deletionFailed) {
        } message: {
            Text("Try deleting the check-in again.")
        }
    }

    private func showEarlierStretch(_ stretch: ClosedRange<TideDay>) {
        let nextPeriod: JournalTrendPeriod
        if stretch.lowerBound >= today.adding(-29) {
            nextPeriod = .month
        } else if stretch.lowerBound >= today.adding(-89) {
            nextPeriod = .quarter
        } else {
            nextPeriod = .all
        }
        if period != nextPeriod {
            preserveSelectionOnPeriodChange = true
            period = nextPeriod
        }
        cursor.select(stretch.lowerBound)
    }

    private func confirmDeletion(_ day: TideDay) {
        guard let entry = entries.first(where: { $0.day == day }) else { return }
        let medicationOnly = entry.answers.isEmpty && entry.medications != nil
        deletion = Deletion(day: day, contents: medicationOnly ? .medications : .checkIn,
                            preservesMedication: !medicationOnly && entry.medications != nil)
    }

    private func delete(_ request: Deletion) {
        do {
            try deleteCheckIn(request.day, request.contents)
            if cursor.selectedDay == request.day { cursor.select(nil) }
        } catch {
            deletionFailed = true
        }
    }
}

#Preview("Before today's check-in") {
    let date = TideDay.calendar.date(from: DateComponents(year: 2026, month: 11, day: 27))!
    let today = TideDay(date, in: .gmt)
    let levels = [3, 3, 4, 3, 2, 2, 3, 4, 4, 5, 4, 3, 4, 5, 4]
    let entries = levels.enumerated().map { index, mood in
        CheckIn(day: today.adding(index - levels.count), mood: mood, energy: max(1, mood - index % 2),
                irritability: 6 - mood, restedness: min(mood, 4), sleep: 405 + index % 6 * 15,
                medications: index == 5 ? [] : nil, revision: 1)
    }
    NavigationStack {
        JournalView(entries: entries, today: today, todayEntry: nil,
                    notes: JournalNotes(entries: entries, today: today, dismissedKind: nil),
                    cursor: JournalDaySelection(), dismissNote: {}, checkIn: {}, openCheckIn: { _ in },
                    deleteCheckIn: { _, _ in }, chooseHistoryMonth: {}, openSettings: {})
    }
    .tint(TidePalette.accent)
}
