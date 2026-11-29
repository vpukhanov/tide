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

    @Test func savesAndReloadsOneEntryPerDayInDateOrder() throws {
        try withStoreURL { url in
            let store = store(at: url)
            let yesterday = today.adding(-1)
            #expect(!store.loadFailed)
            #expect(store.entries.isEmpty)

            let first = try store.save(CheckInDraft(makeCheckIn(on: today)), on: today, today: today)
            let backfillDraft = CheckInDraft(CheckIn(day: yesterday, sleep: 0, revision: 0))
            let backfill = try store.save(backfillDraft, on: yesterday, today: today)
            let updatedDraft = CheckInDraft(CheckIn(day: today, mood: 5, revision: 0))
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
            let completed = CheckInDraft(makeCheckIn(on: tomorrow))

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

    @Test func recoversAfterTheStoreBecomesAvailable() throws {
        try withStoreURL { url in
            let draft = CheckInDraft(makeCheckIn(on: today))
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
            let draft = CheckInDraft(makeCheckIn(on: today))
            let saved = try store(at: url).save(draft, on: today, today: today)
            let store = CheckInStore(makeContainer: { try container(at: url, allowsSave: false) })

            #expect(!store.loadFailed)
            #expect(throws: (any Error).self) {
                try store.save(CheckInDraft(makeCheckIn(on: today, mood: 5)), on: today, today: today)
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
                _ = try store.save(CheckInDraft(makeCheckIn(on: day)), on: day, today: today)
            }
            let improvedMood = CheckInDraft(makeCheckIn(on: today, mood: 5))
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
            let edit = try reopened.save(improvedMood, on: today, today: today, selectHighlight: selectHighlight)
            #expect(edit.highlight == nil)
        }
    }

    @Test func resolvesCheckInsCreatedForTheSameDayInDifferentContexts() throws {
        try withStoreURL { url in
            let container = try container(at: url)
            let store = CheckInStore(makeContainer: { container })
            let saved = try store.save(CheckInDraft(makeCheckIn(on: today)), on: today, today: today)
            let imported = try #require(CheckInDraft(makeCheckIn(on: today, mood: 5))
                .entry(for: today, revision: saved.entry.revision + 1))
            let context = ModelContext(container)
            context.insert(CheckInRecord(imported))
            try context.save()

            store.reload()
            #expect(store.entries == [imported])
            let edit = try store.save(CheckInDraft(makeCheckIn(on: today, mood: 4)), on: today, today: today)
            #expect(edit.entry.revision > imported.revision)
            #expect(self.store(at: url).entries == [edit.entry])
            #expect(try context.fetchCount(FetchDescriptor<CheckInRecord>()) == 2)
        }
    }

    @Test func deletesDuplicateRecordsAndIgnoresLaterOfflineCopies() throws {
        try withStoreURL { url in
            let container = try container(at: url)
            let store = CheckInStore(makeContainer: { container })
            let yesterday = today.adding(-1)
            let kept = try store.save(CheckInDraft(makeCheckIn(on: yesterday)), on: yesterday, today: today)
            let saved = try store.save(CheckInDraft(makeCheckIn(on: today)), on: today, today: today)

            let imports = ModelContext(container)
            imports.insert(CheckInRecord(CheckIn(day: today, mood: 5, revision: saved.entry.revision + 1)))
            try imports.save()

            try store.delete(on: today)
            try store.delete(on: today)
            #expect(store.entries == [kept.entry])
            #expect(try imports.fetchCount(FetchDescriptor<CheckInRecord>()) == 1)
            let deletions = try imports.fetch(FetchDescriptor<DeletedCheckIn>())
            #expect(deletions.count == 1)
            let deletion = try #require(deletions.first)

            let offlineRevision = deletion.revision + 100
            imports.insert(CheckInRecord(CheckIn(day: today, mood: 2, revision: offlineRevision)))
            try imports.save()
            store.reload()
            #expect(store[today] == nil)
            #expect(self.store(at: url)[today] == nil)

            let loggedAgain = try store.save(CheckInDraft(CheckIn(day: today, mood: 4, revision: 0)),
                                             on: today, today: today)
            #expect(loggedAgain.previousEntry == nil)
            #expect(loggedAgain.entry.revision > deletion.revision)
            #expect(self.store(at: url).entries == [kept.entry, loggedAgain.entry])
        }
    }
}
