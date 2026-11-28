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
    let workflow: CheckInWorkflow
    let health: any CheckInHealthAccess
    let reminder: DailyReminder
    private let route = CheckInRoute.shared

    @State private var today = TideDay.today
    @State private var sheet: Sheet?
    @State private var highlightedInsightID: TideInsight.ID?
    @State private var moodShareFailed = false

    private var store: CheckInStore { workflow.store }

    var body: some View {
        let entries = store.entries
        let insights = JournalInsights(entries: entries, today: today, highlightedID: highlightedInsightID)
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
                                insights: insights,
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
        .onChange(of: insights.highlight?.id) { _, id in
            if id == nil { highlightedInsightID = nil }
        }
        .onChange(of: route.isOpenRequested, initial: true) {
            openRequestedCheckIn()
        }
    }

    private func save(_ draft: CheckInDraft, on day: TideDay) throws {
        let current = TideDay.today
        let result = try workflow.save(draft, on: day, today: current, shareMood: shareMood) {
            moodShareFailed = true
        }
        updateDisplayedDay(current)
        if let observation = result.highlight {
            highlightedInsightID = observation.id
        }
        sheet = nil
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
        updateDisplayedDay(workflow.refresh())
    }

    private func updateDisplayedDay(_ current: TideDay) {
        guard current != today else { return }
        today = current
        highlightedInsightID = nil
    }
}
