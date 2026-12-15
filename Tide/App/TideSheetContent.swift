import SwiftUI
import TideShared

struct TideSheetContent: View {
    @Environment(\.dismiss) private var dismiss

    let destination: TidePresentation.Sheet
    let store: CheckInStore
    let health: any CheckInHealthAccess
    let reminder: DailyReminder
    let today: TideDay
    let journalSelection: JournalDaySelection
    let save: (CheckInDraft, TideDay) throws -> Void
    let delete: (TideDay) throws -> Void

    var body: some View {
        NavigationStack {
            switch destination {
            case .editor(let day, let prefill):
                let previousMedications = store.entries.last { $0.day < day && $0.medications != nil }?.medications
                CheckInEditor(day: day, entry: store[day], previousMedications: previousMedications,
                              health: health, prefill: prefill, cancelsReminder: hasReminder(on: day)) { draft in
                    try save(draft, day)
                } delete: {
                    try delete(day)
                }
            case .readOnlyCheckIn(let day):
                Group {
                    if let entry = store[day] {
                        ReadOnlyCheckInView(entry: entry)
                    } else {
                        ContentUnavailableView("Check-in unavailable", systemImage: "calendar.badge.exclamationmark")
                    }
                }
                .background(TidePalette.paper.ignoresSafeArea())
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
                }
            case .historyMonth:
                let month = CheckInHistoryMonth(entries: store.entries, today: today,
                                                anchor: journalSelection.historyMonth)
                CheckInHistoryMonthPicker(month: month, selectMonth: journalSelection.browseHistory)
            case .settings:
                SettingsView(health: health, reminder: reminder, store: store)
            }
        }
        .tint(TidePalette.accent)
        .presentationDetents(destination == .historyMonth ? [.medium, .large] : [.large])
    }

    private func hasReminder(on day: TideDay) -> Bool {
        guard day == today, store[day] == nil, reminder.isEnabled, reminder.status == .ready else { return false }
        let now = Date.now
        let calendar = Calendar.current
        guard let time = calendar.date(bySettingHour: reminder.minuteOfDay / 60, minute: reminder.minuteOfDay % 60,
                                       second: 0, of: now) else { return false }
        return calendar.isDate(time, inSameDayAs: now) && time > now
    }
}
