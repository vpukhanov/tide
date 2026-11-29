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

    private static let models: [any PersistentModel.Type] = [CheckInRecord.self, ShownInsight.self]
    static let schema = Schema(models)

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
                historyObserver = try? HistoryObserver(observedModels: Self.models,
                                                       modelContainer: container)
            }
            let records = try latestRecords(in: ModelContext(container))
            let entries = records.mapValues(\.entry)
            if snapshot.byDay != entries { snapshot = Snapshot(entries) }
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
        let context = ModelContext(container)
        let records = try latestRecords(in: context)
        let previous = records[day]
        let timestamp = Int(Date().timeIntervalSince1970 * 1_000)
        let revision = max(timestamp, (previous?.revision ?? 0) + 1)
        guard day <= today, let entry = draft.entry(for: day, revision: revision) else {
            throw SaveError.invalidEntry
        }

        var entriesByDay = records.mapValues(\.entry)
        let previousEntry = entriesByDay.updateValue(entry, forKey: day)
        let updated = Snapshot(entriesByDay)
        var highlight: TideInsight?
        if day == today, previous == nil, let selectHighlight {
            let shown = Set(try context.fetch(FetchDescriptor<ShownInsight>()).map(\.insightID))
            highlight = selectHighlight(updated.ordered, shown)
            if let highlight { context.insert(ShownInsight(insightID: highlight.id)) }
        }

        if let previous {
            previous.update(with: entry)
        } else {
            context.insert(CheckInRecord(entry))
        }
        try context.save()
        snapshot = updated
        return SaveResult(entry: entry, previousEntry: previousEntry, highlight: highlight)
    }

    private func latestRecords(in context: ModelContext) throws -> [TideDay: CheckInRecord] {
        var records: [TideDay: CheckInRecord] = [:]
        for record in try context.fetch(FetchDescriptor<CheckInRecord>()) {
            let day = record.day
            // CloudKit can import separate records created for the same day while offline.
            if let current = records[day],
               (current.revision, current.recordID.uuidString) >= (record.revision, record.recordID.uuidString) {
                continue
            }
            records[day] = record
        }
        return records
    }

    private static func makeDefaultContainer() throws -> ModelContainer {
        let configuration = ModelConfiguration("Tide", schema: schema, groupContainer: .none,
                                               cloudKitDatabase: .automatic)
        return try ModelContainer(for: schema, configurations: configuration)
    }
}
