import Foundation
import SwiftData
import Testing
import TideShared
@testable import Tide

@MainActor
struct CheckInStoreTests {
    private let today = TideDay(utcDate(2026, 6, 15), in: TideDay.calendar.timeZone)

    private func withStoreURL(_ test: (URL) throws -> Void) throws {
        let files = FileManager.default
        let directory = files.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try files.createDirectory(at: directory, withIntermediateDirectories: false)
        defer { try? files.removeItem(at: directory) }
        try test(directory.appending(path: "Tide.store"))
    }

    private func container(at url: URL, allowsSave: Bool = true) throws -> ModelContainer {
        let schema = CheckInStore.schema
        let configuration = ModelConfiguration(schema: schema, url: url, allowsSave: allowsSave,
                                               cloudKitDatabase: .none)
        return try ModelContainer(for: schema, configurations: configuration)
    }

    private func store(at url: URL) -> CheckInStore {
        CheckInStore(makeContainer: { try container(at: url) })
    }

    @Test func opensAnExistingStoreWithoutMedicationData() throws {
        try withStoreURL { url in
            let entry = CheckIn(day: today, mood: 3, sleep: 0, revision: 7)
            let deletedDay = today.adding(-1)
            try seedStoreBeforeMedicationTracking(at: url, entry: entry, deletedDay: deletedDay)

            let store = store(at: url)
            try #require(!store.loadFailed)
            #expect(store.entries == [entry])

            let context = ModelContext(try container(at: url))
            let deletion = try #require(context.fetch(FetchDescriptor<DeletedCheckIn>()).first)
            #expect(deletion.day == deletedDay)
            #expect(deletion.revision == 6)
            #expect(try context.fetch(FetchDescriptor<ShownInsight>()).map(\.insightID) == ["mood-higher"])
        }
    }

    private func seedStoreBeforeMedicationTracking(at url: URL, entry: CheckIn, deletedDay: TideDay) throws {
        let schema = Schema([PreMedication.CheckInRecord.self, DeletedCheckIn.self, ShownInsight.self])
        let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: configuration)
        let context = ModelContext(container)
        context.insert(PreMedication.CheckInRecord(entry))
        context.insert(DeletedCheckIn(day: deletedDay, revision: 6))
        context.insert(ShownInsight(insightID: "mood-higher"))
        try context.save()
    }

    @Test func savesAndReloadsOneEntryPerDayInDateOrder() throws {
        try withStoreURL { url in
            let store = store(at: url)
            let yesterday = today.adding(-1)
            #expect(!store.loadFailed)
            #expect(store.entries.isEmpty)

            let firstDraft = makeCheckInDraft(answers: makeCheckIn(on: today).answers)
            let first = try store.save(firstDraft, on: today, today: today)
            let backfillDraft = makeCheckInDraft(answers: CheckInAnswers(sleep: 0))
            let backfill = try store.save(backfillDraft, on: yesterday, today: today)
            let updatedDraft = makeCheckInDraft(answers: CheckInAnswers(mood: 5), editing: first.entry)
            let updated = try store.save(updatedDraft, on: today, today: today)

            #expect(updated.entry.revision > first.entry.revision)
            #expect(updated.entry.mood == 5)
            #expect(updated.entry.sleep == nil)
            #expect(store[today] == updated.entry)
            #expect(store.entries == [backfill.entry, updated.entry])

            let reopened = self.store(at: url)
            #expect(!reopened.loadFailed)
            #expect(reopened.entries == [backfill.entry, updated.entry])
            #expect(reopened[yesterday]?.sleep == 0)
        }
    }

    @Test func rejectsFutureAndEmptyCheckInsWithoutSaving() throws {
        try withStoreURL { url in
            let store = store(at: url)
            let tomorrow = today.adding(1)
            let completed = makeCheckInDraft(answers: makeCheckIn(on: tomorrow).answers)

            #expect(throws: CheckInStore.SaveError.invalidEntry) {
                try store.save(completed, on: tomorrow, today: today)
            }
            #expect(throws: CheckInStore.SaveError.invalidEntry) {
                try store.save(CheckInDraft(nil), on: today, today: today)
            }
            #expect(store.entries.isEmpty)
            #expect(self.store(at: url).entries.isEmpty)
        }
    }

    @Test func prefilledChangesRequireConfirmationAgainstTheLatestSavedAnswers() throws {
        try withStoreURL { url in
            let container = try container(at: url)
            let store = CheckInStore(makeContainer: { container })
            let first = makeCheckInDraft(answers: CheckInAnswers(energy: 4))
            let saved = try store.save(first, on: today, today: today).entry
            let draft = CheckInDraft(saved, prefill: CheckInAnswers(energy: 2, sleep: 440))
            var reminders = 0
            let workflow = CheckInWorkflow(store: store, didSaveCheckIn: { _ in reminders += 1 })

            let initial = try #require(throws: CheckInDraft.Replacement.self) {
                try workflow.save(draft, on: today, today: today, shareMood: false)
            }
            #expect(initial.metrics == [.energy])
            #expect(initial.saved == saved.answers)
            #expect(self.store(at: url)[today] == saved)

            let imported = CheckIn(day: today, mood: 4, energy: 1, sleep: 460, revision: saved.revision + 1)
            let context = ModelContext(container)
            context.insert(try CheckInRecord(imported))
            try context.save()
            let changed = try #require(throws: CheckInDraft.Replacement.self) {
                try workflow.save(draft.confirming(initial), on: today, today: today, shareMood: false)
            }
            #expect(changed.metrics == [.energy, .sleep])
            #expect(changed.saved == imported.answers)
            #expect(self.store(at: url)[today] == imported)
            #expect(reminders == 0)

            let result = try workflow.save(draft.confirming(changed), on: today, today: today, shareMood: false)
            #expect(result.entry.answers == CheckInAnswers(mood: 4, energy: 2, sleep: 440))
            #expect(reminders == 1)
        }
    }

    @Test(arguments: [false, true])
    func savingAnUnchangedDraftKeepsThePersistedRevision(afterSync: Bool) throws {
        try withStoreURL { url in
            let container = try container(at: url)
            let store = CheckInStore(makeContainer: { container })
            let original = try store.save(makeCheckInDraft(answers: CheckInAnswers(mood: 3)),
                                          on: today, today: today).entry
            let draft = CheckInDraft(original)

            var latest = original
            if afterSync {
                latest = CheckIn(day: today, mood: 4, revision: original.revision + 1)
                let imported = ModelContext(container)
                imported.insert(try CheckInRecord(latest))
                try imported.save()
            }

            let result = try store.save(draft, on: today, today: today)

            #expect(result.entry == latest)
            #expect(result.previousEntry == latest)
            #expect(result.highlight == nil)
            #expect(store[today] == latest)
            #expect(self.store(at: url)[today] == latest)
        }
    }

    @Test func recoversAfterTheStoreBecomesAvailable() throws {
        try withStoreURL { url in
            let draft = makeCheckInDraft(answers: makeCheckIn(on: today).answers)
            let saved = try store(at: url).save(draft, on: today, today: today)
            var shouldFail = true
            let store = CheckInStore(makeContainer: {
                if shouldFail {
                    shouldFail = false
                    throw CocoaError(.fileReadNoPermission)
                }
                return try container(at: url)
            })

            #expect(store.loadFailed)
            #expect(throws: CheckInStore.SaveError.unavailable) {
                try store.save(draft, on: today, today: today)
            }

            store.reload()
            #expect(!store.loadFailed)
            #expect(store[today] == saved.entry)
        }
    }

    @Test func aFailedWritePreservesTheExistingEntry() throws {
        try withStoreURL { url in
            let draft = makeCheckInDraft(answers: makeCheckIn(on: today).answers)
            let saved = try store(at: url).save(draft, on: today, today: today)
            let store = CheckInStore(makeContainer: { try container(at: url, allowsSave: false) })

            #expect(!store.loadFailed)
            #expect(throws: (any Error).self) {
                try store.save(makeCheckInDraft(answers: makeCheckIn(on: today, mood: 5).answers, editing: saved.entry),
                               on: today, today: today)
            }
            #expect(throws: (any Error).self) { try store.delete(on: today) }
            #expect(store.entries == [saved.entry])
            #expect(self.store(at: url)[today] == saved.entry)
        }
    }

    @Test func highlightsANewInsightWhenTodayIsFirstSaved() throws {
        try withStoreURL { url in
            let store = store(at: url)
            let selectHighlight: ([CheckIn], Set<String>) -> TideInsight? = { entries, shownIDs in
                NewCheckInInsight.select(from: entries, through: today, shownIDs: shownIDs)
            }
            for offset in -27 ... -14 {
                let day = today.adding(offset)
                _ = try store.save(makeCheckInDraft(answers: makeCheckIn(on: day).answers), on: day, today: today)
            }
            let improvedMood = makeCheckInDraft(answers: makeCheckIn(on: today, mood: 5).answers)
            for offset in [-13, -11, -9, -6, -4] {
                let backfill = try store.save(improvedMood, on: today.adding(offset), today: today,
                                              selectHighlight: selectHighlight)
                #expect(backfill.highlight == nil)
            }

            let first = try store.save(improvedMood, on: today, today: today, selectHighlight: selectHighlight)
            #expect(first.highlight?.id == "mood-higher")
            let persisted = try ModelContext(container(at: url)).fetch(FetchDescriptor<ShownInsight>())
            #expect(persisted.map(\.insightID) == ["mood-higher"])

            let reopened = self.store(at: url)
            let edit = try reopened.save(CheckInDraft(reopened[today]), on: today, today: today,
                                         selectHighlight: selectHighlight)
            #expect(edit.highlight == nil)
        }
    }

    @Test func resolvesCheckInsCreatedForTheSameDayInDifferentContexts() throws {
        try withStoreURL { url in
            let container = try container(at: url)
            let store = CheckInStore(makeContainer: { container })
            let draft = makeCheckInDraft(answers: makeCheckIn(on: today).answers)
            let saved = try store.save(draft, on: today, today: today)
            let imported = try #require(CheckInDraft(makeCheckIn(on: today, mood: 5))
                .entry(for: today, revision: saved.entry.revision + 1))
            let context = ModelContext(container)
            context.insert(try CheckInRecord(imported))
            try context.save()

            store.reload()
            #expect(store.entries == [imported])
            var editedDraft = CheckInDraft(store[today])
            editedDraft[.mood] = 4
            let edit = try store.save(editedDraft, on: today, today: today)
            #expect(edit.entry.revision > imported.revision)
            #expect(self.store(at: url).entries == [edit.entry])
            #expect(try context.fetchCount(FetchDescriptor<CheckInRecord>()) == 2)
        }
    }

    @Test func savingAnOpenMedicationDraftPreservesAnswersSyncedInTheMeantime() throws {
        try withStoreURL { url in
            let container = try container(at: url)
            let store = CheckInStore(makeContainer: { container })
            var draft = CheckInDraft(store[today])
            let medication = Medication(name: "Medication A", amount: 5, unit: "mg")
            draft.medications = [medication]

            let imports = ModelContext(container)
            let imported = CheckIn(day: today, mood: 4, sleep: 0, revision: 1)
            imports.insert(try CheckInRecord(imported))
            try imports.save()

            let saved = try store.save(draft, on: today, today: today)
            #expect(saved.entry.answers == imported.answers)
            #expect(saved.entry.medications == [medication])
            #expect(self.store(at: url)[today] == saved.entry)
        }
    }

    @Test func concurrentSavePreservesUneditedAnswersAndAppliesLocalChangesAndClears() throws {
        try withStoreURL { url in
            let container = try container(at: url)
            let store = CheckInStore(makeContainer: { container })
            var initial = CheckInDraft(nil)
            initial[.mood] = 2
            initial[.energy] = 3
            initial[.sleep] = 420
            let original = try store.save(initial, on: today, today: today).entry
            var draft = CheckInDraft(original)
            draft[.mood] = nil
            draft[.energy] = 5

            let imports = ModelContext(container)
            let imported = CheckIn(day: today, mood: 4, energy: 1, irritability: 2, sleep: 0,
                                   revision: original.revision + 1)
            imports.insert(try CheckInRecord(imported))
            try imports.save()

            let saved = try store.save(draft, on: today, today: today)
            #expect(saved.entry.answers == CheckInAnswers(energy: 5, irritability: 2, sleep: 0))
            #expect(self.store(at: url)[today] == saved.entry)
        }
    }

    @Test func deletesDuplicateRecordsAndIgnoresLaterOfflineCopies() throws {
        try withStoreURL { url in
            let container = try container(at: url)
            let store = CheckInStore(makeContainer: { container })
            let yesterday = today.adding(-1)
            let draft = makeCheckInDraft(answers: makeCheckIn(on: today).answers)
            let kept = try store.save(draft, on: yesterday, today: today)
            let saved = try store.save(draft, on: today, today: today)

            let imports = ModelContext(container)
            imports.insert(try CheckInRecord(CheckIn(day: today, mood: 5, revision: saved.entry.revision + 1)))
            try imports.save()

            try store.delete(on: today)
            try store.delete(on: today)
            #expect(store.entries == [kept.entry])
            #expect(try imports.fetchCount(FetchDescriptor<CheckInRecord>()) == 1)
            let deletions = try imports.fetch(FetchDescriptor<DeletedCheckIn>())
            #expect(deletions.count == 1)
            let deletion = try #require(deletions.first)

            let offlineRevision = deletion.revision + 100
            imports.insert(try CheckInRecord(CheckIn(day: today, mood: 2, revision: offlineRevision)))
            try imports.save()
            store.reload()
            #expect(store[today] == nil)
            #expect(self.store(at: url)[today] == nil)

            let loggedAgain = try store.save(makeCheckInDraft(answers: CheckInAnswers(mood: 4)),
                                             on: today, today: today)
            #expect(loggedAgain.previousEntry == nil)
            #expect(loggedAgain.entry.revision > deletion.revision)
            #expect(self.store(at: url).entries == [kept.entry, loggedAgain.entry])
        }
    }
}

private enum PreMedication {
    // This matches the stored check-in shape before medicationData was added.
    @Model final class CheckInRecord {
        var recordID: UUID = UUID()
        var dayDate: Date = Date.distantPast
        var mood = 0
        var energy = 0
        var irritability = 0
        var restedness = 0
        var sleep = 0
        var revision = 0
        var deletionRevision = 0

        init(_ entry: CheckIn) {
            dayDate = entry.day.chartDate
            mood = entry.mood ?? -1
            energy = entry.energy ?? -1
            irritability = entry.irritability ?? -1
            restedness = entry.restedness ?? -1
            sleep = entry.sleep ?? -1
            revision = entry.revision
        }
    }
}
