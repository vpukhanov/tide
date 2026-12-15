import Foundation
import Observation
import SwiftData
import TideShared

@MainActor
@Observable
final class CheckInStore {
    private struct Snapshot {
        let byDay: [TideDay: CheckIn]
        let ordered: [CheckIn]

        init(_ byDay: [TideDay: CheckIn]) {
            self.byDay = byDay
            ordered = byDay.values.sorted { $0.day < $1.day }
        }
    }

    private struct Records {
        let all: [CheckInRecord]
        let latest: [TideDay: CheckInRecord]
        let deletedThrough: [TideDay: Int]

        init(in context: ModelContext) throws {
            let deletions = try context.fetch(FetchDescriptor<DeletedCheckIn>())
            deletedThrough = Dictionary(deletions.map { ($0.day, $0.revision) }, uniquingKeysWith: max)
            all = try context.fetch(FetchDescriptor<CheckInRecord>())
            var latest: [TideDay: CheckInRecord] = [:]
            for record in all {
                let day = record.day
                // A check-in made or edited without seeing a deletion cannot bring back that day.
                if let deleted = deletedThrough[day], record.deletionRevision < deleted { continue }
                // CloudKit can import separate records created for the same day while offline.
                if let current = latest[day],
                   (current.deletionRevision, current.revision, current.recordID.uuidString)
                    >= (record.deletionRevision, record.revision, record.recordID.uuidString) {
                    continue
                }
                latest[day] = record
            }
            self.latest = latest
        }
    }

    static let schema = Schema([CheckInRecord.self, ShownInsight.self, DeletedCheckIn.self])

    private var snapshot = Snapshot([:])
    private var container: ModelContainer?
    private var historyObserver: HistoryObserver?
    private let makeContainer: @MainActor () throws -> ModelContainer
    private(set) var loadFailed = false

    init(makeContainer: @escaping @MainActor () throws -> ModelContainer = CheckInStore.makeDefaultContainer) {
        self.makeContainer = makeContainer
        reload()
    }

    /// One entry per day, ordered from oldest to newest.
    var entries: [CheckIn] { snapshot.ordered }
    var remoteChangeCount: Int? { historyObserver?.eventCounter }

    subscript(day: TideDay) -> CheckIn? { snapshot.byDay[day] }

    func reload() {
        do {
            let container = try container ?? makeContainer()
            self.container = container
            if historyObserver == nil {
                historyObserver = try? HistoryObserver(observedModels: [CheckInRecord.self, DeletedCheckIn.self],
                                                       modelContainer: container)
            }
            let records = try Records(in: ModelContext(container))
            let entries = records.latest.mapValues(\.entry)
            updateSnapshot(with: entries)
            loadFailed = false
        } catch {
            loadFailed = true
        }
    }

    struct SaveResult {
        let entry: CheckIn
        let previousEntry: CheckIn?
        let highlight: TideInsight?
    }

    enum SaveError: Error {
        case unavailable, invalidEntry
    }

    func save(_ draft: CheckInDraft, on day: TideDay, today: TideDay,
              selectHighlight: (([CheckIn], Set<String>) -> TideInsight?)? = nil) throws -> SaveResult {
        guard !loadFailed, let container else { throw SaveError.unavailable }
        guard day <= today, draft.canSave else { throw SaveError.invalidEntry }
        let context = ModelContext(container)
        let records = try Records(in: context)
        let previous = records.latest[day]
        let revision = nextRevision(after: previous?.revision ?? records.deletedThrough[day] ?? 0)
        var entriesByDay = records.latest.mapValues(\.entry)
        let previousEntry = entriesByDay[day]
        try draft.checkReplacements(against: previousEntry)
        let inherited = entriesByDay.values.lazy
            .filter { $0.day < day && $0.medications != nil }
            .max { $0.day < $1.day }?.medications
        let resolvedDraft = draft.resolving(against: previousEntry, inheritedMedications: inherited)
        guard let entry = resolvedDraft.entry(for: day, revision: revision) else {
            throw SaveError.invalidEntry
        }

        // An unchanged save must not outrank a real edit from a device that has yet to sync.
        if let previousEntry, previousEntry.answers == entry.answers,
           Medication.sameList(previousEntry.medications, entry.medications) {
            updateSnapshot(with: entriesByDay)
            return SaveResult(entry: previousEntry, previousEntry: previousEntry, highlight: nil)
        }

        entriesByDay[day] = entry
        let updated = Snapshot(entriesByDay)
        var highlight: TideInsight?
        if day == today, previousEntry?.answers.isEmpty != false, !entry.answers.isEmpty, let selectHighlight {
            let shown = Set(try context.fetch(FetchDescriptor<ShownInsight>()).map(\.insightID))
            highlight = selectHighlight(updated.ordered, shown)
            if let highlight { context.insert(ShownInsight(insightID: highlight.id)) }
        }

        if let previous {
            try previous.update(with: entry)
        } else {
            context.insert(try CheckInRecord(entry, deletionRevision: records.deletedThrough[day] ?? 0))
        }
        try context.save()
        snapshot = updated
        return SaveResult(entry: entry, previousEntry: previousEntry, highlight: highlight)
    }

    enum DeleteContents: Equatable {
        case checkIn, medications
    }

    func delete(on day: TideDay, contents: DeleteContents = .checkIn) throws {
        guard !loadFailed, let container else { throw SaveError.unavailable }
        let context = ModelContext(container)
        let records = try Records(in: context)
        var entries = records.latest.mapValues(\.entry)
        if let entry = entries[day],
           contents == .checkIn ? !entry.answers.isEmpty : entry.medications != nil {
            let revision = nextRevision(after: entry.revision)
            let answers = contents == .checkIn ? CheckInAnswers() : entry.answers
            let medications = contents == .medications ? nil : entry.medications
            context.insert(DeletedCheckIn(day: day, revision: revision))
            for record in records.all where record.day == day {
                context.delete(record)
            }
            if answers.isEmpty && medications == nil {
                entries.removeValue(forKey: day)
            } else {
                // Retain the other answers in the new deletion generation so offline copies cannot undo the removal.
                let retained = CheckIn(day: day, answers: answers, medications: medications, revision: revision)
                context.insert(try CheckInRecord(retained, deletionRevision: revision))
                entries[day] = retained
            }
            try context.save()
        }
        updateSnapshot(with: entries)
    }

    private func updateSnapshot(with entries: [TideDay: CheckIn]) {
        if snapshot.byDay != entries { snapshot = Snapshot(entries) }
    }

    private func nextRevision(after revision: Int) -> Int {
        let timestamp = Int(Date().timeIntervalSince1970 * 1_000)
        return max(timestamp, revision + 1)
    }

    private static func makeDefaultContainer() throws -> ModelContainer {
        let configuration = ModelConfiguration("Tide", schema: schema, groupContainer: .none,
                                               cloudKitDatabase: .automatic)
        return try ModelContainer(for: schema, configurations: configuration)
    }
}
