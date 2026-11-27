import SwiftUI
import TideShared
import UIKit

struct TideRootView: View {
    private enum Sheet: Identifiable {
        case editor(TideDay), settings

        var id: String {
            switch self {
            case .editor(let day): "editor-\(day.key)"
            case .settings: "settings"
            }
        }
    }

    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(HealthPreference.shareMood) private var shareMood = false
    let store: CheckInStore
    let reminder: DailyReminder
    let usesSampleData: Bool
    private let route = CheckInRoute.shared

    @State private var health = HealthAccess()
    @State private var today = TideDay.today
    @State private var sheet: Sheet?
    @State private var highlight: TideInsight?
    @State private var moodShareFailed = false

    var body: some View {
        let entries = store.entries
        Group {
            if store.loadFailed {
                ContentUnavailableView {
                    Label("Check-ins unavailable", systemImage: "lock")
                } description: {
                    Text("Tide couldn’t open your saved check-ins.")
                } actions: {
                    Button(action: refreshDay) {
                        Text("Try Again").foregroundStyle(TidePalette.onAccent)
                    }
                    .buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(TidePalette.paper)
            } else if entries.isEmpty {
                EmptyJournalView(startCheckIn: openToday, openSettings: { sheet = .settings })
            } else {
                NavigationStack {
                    JournalView(entries: entries, today: today, todayEntry: store[today],
                                highlight: highlight,
                                checkIn: openToday,
                                openCheckIn: { sheet = .editor($0) },
                                openSettings: { sheet = .settings })
                }
            }
        }
        .tint(TidePalette.accent)
        .sheet(item: $sheet, onDismiss: openRequestedCheckIn) { destination in
            NavigationStack {
                switch destination {
                case .editor(let day):
                    CheckInEditor(day: day, entry: store[day], health: health) { draft in
                        try save(draft, on: day)
                    }
                case .settings:
                    SettingsView(health: health, reminder: reminder)
                }
            }
            .tint(TidePalette.accent)
        }
        .alert("Mood couldn’t be shared", isPresented: $moodShareFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your check-in is saved in Tide. You can review Tide’s permissions in Apple Health.")
        }
        .onAppear(perform: refreshDay)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { refreshDay() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in refreshDay() }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) {
            _ in refreshDay()
        }
        .onOpenURL { url in
            if url == URL(string: "tidevibed://check-in") { route.requestOpen() }
        }
        .onChange(of: store.loadFailed) { _, failed in
            if !failed { openRequestedCheckIn() }
        }
        .onChange(of: store.remoteChangeCount) { _, _ in
            refreshDay()
        }
        .onChange(of: route.isOpenRequested, initial: true) {
            openRequestedCheckIn()
        }
    }

    private func save(_ draft: CheckInDraft, on day: TideDay) throws {
        let result = try store.save(draft, on: day, today: .today)
        if !usesSampleData { reminder.checkInSaved(on: day) }
        if let observation = result.highlight {
            highlight = observation
        } else if let displayed = highlight {
            highlight = InsightEngine.observations(in: store.entries, through: .today)
                .first { $0.id == displayed.id }
        }
        sheet = nil
        if shareMood, !usesSampleData {
            Task {
                do {
                    try await health.shareMood(result.entry)
                } catch {
                    moodShareFailed = true
                }
            }
        }
    }

    private func openToday() {
        refreshDay()
        guard !store.loadFailed else { return }
        if sheet == nil { sheet = .editor(today) }
    }

    private func openRequestedCheckIn() {
        guard route.isOpenRequested else { return }
        openToday()
        if case .editor(let day) = sheet, day == today {
            route.consumeOpenRequest()
        }
    }

    private func refreshDay() {
        store.reload()
        let current = TideDay.today
        if current != today {
            today = current
            highlight = nil
        }
        store.refreshWidget(on: current)
        if !usesSampleData { reminder.refresh() }
    }
}
