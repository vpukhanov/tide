import TideShared

enum MedicationDifference: Equatable {
    case added(Medication)
    case stopped(Medication)
    case changed(previous: Medication, current: Medication)
}

struct MedicationChange: Equatable {
    let day: TideDay
    let isBaseline: Bool
    let changes: [MedicationDifference]
}

struct MedicationTimeline {
    private let snapshots: [(day: TideDay, list: [Medication])]
    private let eventsByDay: [TideDay: MedicationChange]
    let events: [MedicationChange]

    init(entries: [CheckIn]) {
        snapshots = entries.compactMap { entry in
            entry.medications.map { (entry.day, $0) }
        }.sorted { $0.day < $1.day }

        var previous: [Medication]?
        var events: [MedicationChange] = []
        for snapshot in snapshots {
            let differences = Self.differences(from: previous ?? [], to: snapshot.list)
            if previous == nil || !differences.isEmpty {
                events.append(MedicationChange(day: snapshot.day, isBaseline: previous == nil, changes: differences))
            }
            previous = snapshot.list
        }
        self.events = events
        eventsByDay = Dictionary(events.map { ($0.day, $0) }, uniquingKeysWith: { _, latest in latest })
    }

    func previousList(on day: TideDay) -> [Medication]? {
        snapshots.last { $0.day < day }?.list
    }

    func event(on day: TideDay) -> MedicationChange? {
        eventsByDay[day]
    }

    static func hasSameMedications(_ previous: [Medication]?, _ current: [Medication]?) -> Bool {
        guard let previous, let current else { return previous == nil && current == nil }
        return differences(from: previous, to: current).isEmpty
    }

    private static func differences(from previous: [Medication], to current: [Medication]) -> [MedicationDifference] {
        let previousByID = Dictionary(previous.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let currentIDs = Set(current.map(\.id))
        var unmatchedPrevious = previous.filter { !currentIDs.contains($0.id) }
        let changedOrAdded = current.compactMap { medication -> MedicationDifference? in
            if let old = previousByID[medication.id] {
                return old == medication ? nil : .changed(previous: old, current: medication)
            }
            // Independently entered lists can describe the same medication with different IDs.
            if let match = unmatchedPrevious.firstIndex(where: {
                $0.name == medication.name && $0.amount == medication.amount && $0.unit == medication.unit
            }) {
                unmatchedPrevious.remove(at: match)
                return nil
            }
            return .added(medication)
        }
        return changedOrAdded + unmatchedPrevious.map(MedicationDifference.stopped)
    }
}
