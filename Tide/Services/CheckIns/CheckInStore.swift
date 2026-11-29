import Foundation
import Observation
import SwiftData
import TideShared
import WidgetKit

@MainActor
@Observable
final class CheckInStore {
    private var entriesByDay: [TideDay: CheckIn] = [:]
    private var container: ModelContainer?
    private var historyObserver: HistoryObserver?
    private let makeContainer: @MainActor () throws -> ModelContainer
    private let publishWidgetState: @MainActor (TideDay, Bool) -> Void
    private(set) var loadFailed = false

    init(makeContainer: @escaping @MainActor () throws -> ModelContainer = CheckInStore.makeDefaultContainer,
         publishWidgetState: @escaping @MainActor (TideDay, Bool) -> Void = CheckInStore.updateWidgetState) {
        self.makeContainer = makeContainer
        self.publishWidgetState = publishWidgetState
        reload()
    }

    var entries: [CheckIn] { entriesByDay.values.sorted { $0.day < $1.day } }
    var remoteChangeCount: Int? { historyObserver?.eventCounter }

    subscript(day: TideDay) -> CheckIn? { entriesByDay[day] }

    func reload() {
        do {
            let container = try container ?? makeContainer()
            self.container = container
            if historyObserver == nil {
                historyObserver = try? HistoryObserver(observedModels: [CheckInRecord.self, ShownInsight.self],
                                                       modelContainer: container)
            }
            let records = try latestRecords(in: ModelContext(container))
            let entries = records.mapValues(\.entry)
            if entriesByDay != entries { entriesByDay = entries }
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

    func save(_ draft: CheckInDraft, on day: TideDay, today: TideDay) throws -> SaveResult {
        guard !loadFailed, let container else { throw SaveError.unavailable }
        let context = ModelContext(container)
        let records = try latestRecords(in: context)
        let previous = records[day]
        let timestamp = Int(Date().timeIntervalSince1970 * 1_000)
        let revision = max(timestamp, (previous?.revision ?? 0) + 1)
        guard day <= today, let entry = draft.entry(for: day, revision: revision) else {
            throw SaveError.invalidEntry
        }

        var updated = records.mapValues(\.entry)
        let previousEntry = updated[day]
        updated[day] = entry
        var highlight: TideInsight?
        if day == today, previous == nil {
            let sorted = updated.values.sorted { $0.day < $1.day }
            let prior = Set(InsightEngine.observations(in: sorted, through: day.adding(-1)).map(\.id))
            let shown = Set(try context.fetch(FetchDescriptor<ShownInsight>()).map(\.insightID))
            highlight = InsightEngine.observations(in: sorted, through: today)
                .first { !shown.contains($0.id) && !prior.contains($0.id) }
            if let highlight { context.insert(ShownInsight(insightID: highlight.id)) }
        }

        if let previous {
            previous.update(with: entry)
        } else {
            context.insert(CheckInRecord(entry))
        }
        try context.save()
        entriesByDay = updated
        refreshWidget(on: today)
        return SaveResult(entry: entry, previousEntry: previousEntry, highlight: highlight)
    }

    func refreshWidget(on day: TideDay) {
        guard !loadFailed else { return }
        publishWidgetState(day, entriesByDay[day] != nil)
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

    private static func updateWidgetState(on day: TideDay, complete: Bool) {
        if CheckInWidgetState.update(day: day, complete: complete) {
            WidgetCenter.shared.reloadTimelines(ofKind: CheckInWidgetState.kind)
        }
    }

    private static func makeDefaultContainer() throws -> ModelContainer {
        let schema = Schema([CheckInRecord.self, ShownInsight.self])
        let configuration = ModelConfiguration("Tide", schema: schema, groupContainer: .none,
                                               cloudKitDatabase: .automatic)
        return try ModelContainer(for: schema, configurations: configuration)
    }
}
