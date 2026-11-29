import SwiftUI
import TideShared

struct TideSheetContent: View {
    let destination: TidePresentation.Sheet
    let store: CheckInStore
    let health: any CheckInHealthAccess
    let reminder: DailyReminder
    let save: (CheckInDraft, TideDay) throws -> Void

    var body: some View {
        NavigationStack {
            switch destination {
            case .editor(let day):
                CheckInEditor(day: day, entry: store[day], health: health) { draft in
                    try save(draft, day)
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
