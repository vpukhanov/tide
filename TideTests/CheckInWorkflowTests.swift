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

        var draft = CheckInDraft(nil)
        draft.answers.energy = 3
        let saved = try workflow.save(draft, on: day, today: current, shareMood: false)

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
            try workflow.save(CheckInDraft(nil), on: day, today: day, shareMood: true)
        }
        #expect(store[day] == nil)
    }

    @Test func refreshPublishesTheDayBeforeUpdatingReminders() {
        var widgetDays: [TideDay] = []
        var reminderRefreshCount = 0
        let store = makeStore()
        let workflow = CheckInWorkflow(store: store, refreshReminders: {
            #expect(widgetDays.count == 1)
            reminderRefreshCount += 1
        }, publishWidgetState: { day, _ in
            widgetDays.append(day)
        })

        let day = workflow.refresh()

        #expect(widgetDays == [day])
        #expect(reminderRefreshCount == 1)
    }

    @Test func successfulSavesPublishWhetherTodaysEntryExists() throws {
        let store = makeStore()
        let today = TideDay(utcDate(2026, 6, 15), in: .gmt)
        var published: [Bool] = []
        let workflow = CheckInWorkflow(store: store, publishWidgetState: { day, saved in
            #expect(day == today)
            #expect(saved == (store[today] != nil))
            published.append(saved)
        })

        let draft = makeCheckInDraft(answers: CheckInAnswers(energy: 3))
        _ = try workflow.save(draft, on: today.adding(-1), today: today, shareMood: false)
        _ = try workflow.save(draft, on: today, today: today, shareMood: false)
        #expect(published == [false, true])
    }

    @Test func deletingTodaysEntryUpdatesTheWidgetAndReminders() throws {
        let store = makeStore()
        let today = TideDay(utcDate(2026, 6, 15), in: .gmt)
        let draft = makeCheckInDraft(answers: makeCheckIn(on: today).answers)
        _ = try store.save(draft, on: today, today: today)

        var publishedSavedStates: [Bool] = []
        var reminderRefreshCount = 0
        let workflow = CheckInWorkflow(store: store, refreshReminders: {
            #expect(store[today] == nil)
            reminderRefreshCount += 1
        }, publishWidgetState: { day, saved in
            #expect(day == today)
            publishedSavedStates.append(saved)
        })

        try workflow.delete(on: today, today: today)

        #expect(store[today] == nil)
        #expect(publishedSavedStates == [false])
        #expect(reminderRefreshCount == 1)
    }

    @Test func aFailedMoodRemovalCanBeRetriedWithoutResavingTheJournal() async throws {
        let store = makeStore()
        let day = TideDay(utcDate(2026, 6, 15), in: .gmt)
        var exports: [Int?] = []
        let workflow = CheckInWorkflow(store: store, writeMood: { entry in
            exports.append(entry.mood)
            if entry.mood == nil, exports.count == 2 { throw ExportError() }
        })

        let initial = makeCheckInDraft(answers: makeCheckIn(on: day).answers)
        _ = try workflow.save(initial, on: day, today: day, shareMood: true)
        await workflow.waitForMoodSharing()
        let draft = makeCheckInDraft(answers: CheckInAnswers(energy: 3), editing: store[day])
        let saved = try workflow.save(draft, on: day, today: day, shareMood: true)
        await workflow.waitForMoodSharing()
        #expect(workflow.moodShareFailed)
        #expect(store[day] == saved.entry)

        workflow.retryMoodSharing(shareMood: true)
        await workflow.waitForMoodSharing()
        #expect(exports == [3, nil, nil])
        #expect(!workflow.moodShareFailed)
        #expect(store[day] == saved.entry)
    }

    @Test func moodFreeSavesKeepTheBestEffortRemovalFallback() async throws {
        let store = makeStore()
        let day = TideDay(utcDate(2026, 6, 15), in: .gmt)
        var exports: [Int?] = []
        let workflow = CheckInWorkflow(store: store, writeMood: { entry in
            exports.append(entry.mood)
            throw ExportError()
        })
        let draft = makeCheckInDraft(answers: CheckInAnswers(energy: 3))

        _ = try workflow.save(draft, on: day, today: day, shareMood: true)
        await workflow.waitForMoodSharing()
        #expect(exports.isEmpty)

        _ = try workflow.save(draft, on: day, today: day, shareMood: true)
        await workflow.waitForMoodSharing()
        #expect(exports == [nil])
        #expect(!workflow.moodShareFailed)
    }

    @Test func aNewerClearSupersedesQueuedMoodAndTheEarlierFailure() async throws {
        let store = makeStore()
        let day = TideDay(utcDate(2026, 6, 15), in: .gmt)
        var exports: [Int?] = []
        var updateWhileWriting: (() throws -> Void)?
        let workflow = CheckInWorkflow(store: store, writeMood: { entry in
            exports.append(entry.mood)
            if let update = updateWhileWriting {
                updateWhileWriting = nil
                try update()
                throw ExportError()
            }
        })
        updateWhileWriting = {
            var update = CheckInDraft(store[day])
            update[.mood] = 5
            _ = try workflow.save(update, on: day, today: day, shareMood: true)
            let draft = makeCheckInDraft(answers: CheckInAnswers(energy: 3), editing: store[day])
            _ = try workflow.save(draft, on: day, today: day, shareMood: true)
        }

        let initial = makeCheckInDraft(answers: makeCheckIn(on: day).answers)
        _ = try workflow.save(initial, on: day, today: day, shareMood: true)
        await workflow.waitForMoodSharing()
        #expect(exports == [3, nil])
        #expect(!workflow.moodShareFailed)
        #expect(store[day]?.mood == nil)
    }

    @Test func turningSharingOffDropsQueuedAndFailedOperations() async throws {
        let store = makeStore()
        let day = TideDay(utcDate(2026, 6, 15), in: .gmt)
        var exports: [Int?] = []
        let workflow = CheckInWorkflow(store: store, writeMood: { entry in
            exports.append(entry.mood)
            throw ExportError()
        })
        let draft = makeCheckInDraft(answers: makeCheckIn(on: day).answers)

        _ = try workflow.save(draft, on: day, today: day, shareMood: false)
        await workflow.waitForMoodSharing()
        #expect(exports.isEmpty)

        _ = try workflow.save(draft, on: day, today: day, shareMood: true)
        workflow.setMoodSharingEnabled(false)
        await workflow.waitForMoodSharing()
        #expect(exports.isEmpty)

        _ = try workflow.save(draft, on: day, today: day, shareMood: true)
        await workflow.waitForMoodSharing()
        #expect(workflow.moodShareFailed)
        workflow.setMoodSharingEnabled(false)
        workflow.retryMoodSharing(shareMood: false)
        await workflow.waitForMoodSharing()
        #expect(exports == [3])
        #expect(!workflow.moodShareFailed)
    }

    private struct ExportError: Error {}

    private func makeStore() -> CheckInStore {
        CheckInStore(makeContainer: {
            let schema = CheckInStore.schema
            let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
            return try ModelContainer(for: schema, configurations: configuration)
        })
    }
}
