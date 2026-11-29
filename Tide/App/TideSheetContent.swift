import SwiftUI
import TideShared

struct TideSheetContent: View {
    let destination: TidePresentation.Sheet
    let store: CheckInStore
    let health: any CheckInHealthAccess
    let reminder: DailyReminder
    let save: (CheckInDraft, TideDay) throws -> Void
    let delete: (TideDay) throws -> Void

    var body: some View {
        NavigationStack {
            switch destination {
            case .editor(let day):
                let timeline = MedicationTimeline(entries: store.entries)
                CheckInEditor(day: day, entry: store[day], previousMedications: timeline.previousList(on: day),
                              health: health) { draft in
                    try save(draft, day)
                } delete: {
                    try delete(day)
                }
            case .readOnlyCheckIn(let day):
                if let entry = store[day] {
                    ReadOnlyCheckInView(entry: entry)
                }
            case .settings:
                SettingsView(health: health, reminder: reminder, store: store)
            }
        }
        .tint(TidePalette.accent)
    }
}
