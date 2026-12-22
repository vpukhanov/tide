import AppIntents
import SwiftUI
import TideShared
import UIKit

struct TideRootView: View {
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(HealthPreference.shareMood) private var shareMood = false
    @AppStorage("showCheckInSiriTip") private var showCheckInSiriTip = true
    @AppStorage(JournalNoteDismissals.defaultsKey) private var dismissedJournalNoteKind = ""

    let workflow: CheckInWorkflow
    let health: any CheckInHealthAccess
    let reminder: DailyReminder
    private let route = CheckInRoute.shared

    @State private var presentation = TidePresentation(today: .today)
    @State private var journalSelection = JournalDaySelection()
    @State private var savedDay: TideDay?

    private var store: CheckInStore { workflow.store }

    private var moodFailure: Binding<Bool> {
        Binding {
            workflow.moodShareFailed
        } set: { presented in
            if !presented { workflow.dismissMoodShareFailure() }
        }
    }

    var body: some View {
        let today = presentation.today
        let entries = store.entries
        let notes = JournalNotes(entries: entries, today: today,
                                 dismissedKind: dismissedJournalNoteKind.isEmpty ? nil : dismissedJournalNoteKind)

        NavigationStack {
            if store.loadFailed {
                JournalUnavailableView(retry: refreshDay)
            } else {
                JournalView(entries: entries, today: today, todayEntry: store[today], notes: notes,
                            cursor: journalSelection,
                            dismissNote: {
                                if let kind = notes.candidate?.kind.rawValue {
                                    dismissedJournalNoteKind = kind
                                }
                            },
                            checkIn: openToday, openCheckIn: openCheckIn, deleteCheckIn: deleteCheckIn,
                            chooseHistoryMonth: { presentation.sheet = .historyMonth },
                            openSettings: { presentation.sheet = .settings })
                    .safeAreaInset(edge: .bottom) {
                        if showCheckInSiriTip, savedDay == today, store[today] != nil {
                            SiriTipView(intent: OpenCheckInIntent(), isVisible: $showCheckInSiriTip)
                                .frame(maxWidth: TideSpacing.formWidth)
                                .padding(.horizontal, TideSpacing.lg)
                        }
                    }
            }
        }
        .tint(TidePalette.accent)
        .sheet(item: $presentation.sheet, onDismiss: openRequestedCheckIn) { destination in
            TideSheetContent(destination: destination, store: store, health: health, reminder: reminder,
                             today: presentation.today, journalSelection: journalSelection, save: save,
                             delete: { try deleteCheckIn($0, contents: .medications) })
        }
        .alert("Couldn’t update mood in Apple Health", isPresented: moodFailure) {
            Button("Try Again") { workflow.retryMoodSharing(shareMood: shareMood) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Your check-in is saved in Tide. You can review Tide’s permissions in Apple Health.")
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active { refreshDay() }
        }
        .onChange(of: shareMood, initial: true) { workflow.setMoodSharingEnabled(shareMood) }
        .task {
            for await _ in NotificationCenter.default.messages(of: Calendar.self, for: .calendarDayChanged) {
                refreshDay()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            refreshDay()
        }
        .onOpenURL { url in
            if url == URL(string: "tidevibed://check-in") { route.requestOpen() }
        }
        .onChange(of: store.remoteChangeCount) { refreshDay() }
        .onChange(of: noteDismissalToken, initial: true) { _, _ in
            reconcileDismissedJournalNote()
        }
        .onChange(of: route.pending, initial: true) { openRequestedCheckIn() }
    }

    private func save(_ draft: CheckInDraft, on day: TideDay) throws {
        let current = TideDay.today
        let result = try workflow.save(draft, on: day, today: current, shareMood: shareMood)
        presentation.updateDay(current)
        savedDay = day
        presentation.sheet = nil
    }

    private func openToday() {
        refreshDay()
        guard !store.loadFailed else { return }
        presentation.openCheckIn(on: presentation.today)
    }

    private func openCheckIn(_ day: TideDay) {
        presentation.openCheckIn(on: day)
    }

    private func deleteCheckIn(_ day: TideDay, contents: CheckInStore.DeleteContents) throws {
        let current = TideDay.today
        try workflow.delete(on: day, today: current, contents: contents)
        presentation.updateDay(current)
    }

    private func openRequestedCheckIn() {
        if route.pending != nil { refreshDay() }
    }

    private func refreshDay() {
        let today = TideDay.today
        workflow.refresh(on: today)
        presentation.updateDay(today)
        if let request = route.pending, presentation.openRequestedCheckIn(request, storeAvailable: !store.loadFailed) {
            route.consumeOpenRequest()
        }
    }

    private var noteDismissalToken: String {
        let today = presentation.today
        let todaySaved = store.entries.contains { $0.day == today && !$0.answers.isEmpty }
        let kind = JournalNoteEngine.currentNote(in: store.entries, through: today)?.kind.rawValue ?? ""
        return "\(today.key)|\(todaySaved)|\(kind)"
    }

    private func reconcileDismissedJournalNote() {
        let today = presentation.today
        let todaySaved = store.entries.contains { $0.day == today && !$0.answers.isEmpty }
        let candidate = JournalNoteEngine.currentNote(in: store.entries, through: today)
        let next = JournalNoteDismissals.reconciledKind(
            dismissedKind: dismissedJournalNoteKind.isEmpty ? nil : dismissedJournalNoteKind,
            candidate: candidate,
            todaySaved: todaySaved
        )
        dismissedJournalNoteKind = next ?? ""
    }
}

private struct JournalUnavailableView: View {
    let retry: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("Check-ins unavailable", systemImage: "lock")
        } description: {
            Text("Tide couldn’t open your saved check-ins.")
        } actions: {
            Button(action: retry) {
                Text("Try Again").foregroundStyle(TidePalette.onAccent)
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(TidePalette.paper)
    }
}
