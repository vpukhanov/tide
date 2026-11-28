import SwiftData
import Testing
import TideShared
@testable import Tide

@MainActor
struct CheckInWorkflowTests {
    @Test func savingCancelsTheReminderAfterPersistingTheEditedDay() throws {
        let current = TideDay(utcDate(2026, 6, 15), in: .gmt)
        let day = current.adding(-1)
        let store = makeStore()
        var reminderDays: [TideDay] = []
        let workflow = CheckInWorkflow(store: store, didSaveCheckIn: { savedDay in
            #expect(store[savedDay] != nil)
            reminderDays.append(savedDay)
        })

        let saved = try workflow.save(CheckInDraft(makeCheckIn(on: day)), on: day, today: current,
                                      shareMood: false, onMoodShareFailure: {})

        #expect(store[day] == saved.entry)
        #expect(reminderDays == [day])
    }

    @Test func aRejectedSaveSkipsTheReminderAndMoodShare() {
        let day = TideDay(utcDate(2026, 6, 15), in: .gmt)
        let store = makeStore()
        let workflow = CheckInWorkflow(store: store, didSaveCheckIn: { _ in
            Issue.record("A rejected check-in should not cancel a reminder")
        }, writeMood: { _ in
            Issue.record("A rejected check-in should not share mood")
        })

        #expect(throws: CheckInStore.SaveError.invalidEntry) {
            try workflow.save(CheckInDraft(nil), on: day, today: day, shareMood: true,
                              onMoodShareFailure: {})
        }
        #expect(store[day] == nil)
    }

    @Test func refreshPublishesTheDayBeforeUpdatingReminders() {
        var widgetDays: [TideDay] = []
        var reminderRefreshCount = 0
        let store = makeStore { day, _ in widgetDays.append(day) }
        let workflow = CheckInWorkflow(store: store, refreshReminders: {
            #expect(widgetDays.count == 1)
            reminderRefreshCount += 1
        })

        let day = workflow.refresh()

        #expect(widgetDays == [day])
        #expect(reminderRefreshCount == 1)
    }

    private func makeStore(publishWidgetState: @escaping @MainActor (TideDay, Bool) -> Void = { _, _ in }) -> CheckInStore {
        CheckInStore(makeContainer: {
            let schema = Schema([CheckInRecord.self, ShownInsight.self])
            let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
            return try ModelContainer(for: schema, configurations: configuration)
        }, publishWidgetState: publishWidgetState)
    }
}
