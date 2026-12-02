import Observation
import TideShared

@MainActor
@Observable
final class MoodSharing {
    private struct Update {
        let entry: CheckIn
        let reportsFailure: Bool
    }

    private let write: @MainActor (CheckIn) async throws -> Void
    @ObservationIgnored private var pending: [TideDay: Update] = [:]
    @ObservationIgnored private var failedDays: Set<TideDay> = []
    @ObservationIgnored private var current: Update?
    @ObservationIgnored private var worker: Task<Void, Never>?
    @ObservationIgnored private var generation = 0
    @ObservationIgnored private var isEnabled = false
    private(set) var showsFailure = false

    init(write: @escaping @MainActor (CheckIn) async throws -> Void) {
        self.write = write
    }

    func setEnabled(_ enabled: Bool) {
        guard enabled != isEnabled else { return }
        isEnabled = enabled
        if !enabled {
            generation += 1
            pending.removeAll()
            failedDays.removeAll()
            showsFailure = false
        }
    }

    func enqueue(_ entry: CheckIn, previous: CheckIn?) {
        guard isEnabled, entry.mood != nil || previous != nil else { return }
        // Repeat a removal when editing an existing mood-free entry. Surface errors for a known mood change.
        let day = entry.day
        let reportsFailure = entry.mood != nil || previous?.mood != nil || failedDays.contains(day)
            || pending[day]?.reportsFailure == true || (current?.entry.day == day && current?.reportsFailure == true)
        pending[day] = Update(entry: entry, reportsFailure: reportsFailure)
        failedDays.remove(day)
        if failedDays.isEmpty { showsFailure = false }
        startWorker()
    }

    func discard(on day: TideDay) {
        pending.removeValue(forKey: day)
        failedDays.remove(day)
        if current?.entry.day == day { current = nil }
        if failedDays.isEmpty { showsFailure = false }
    }

    func retry(latestEntry: (TideDay) -> CheckIn?) {
        guard isEnabled else { return }
        for day in failedDays {
            if let entry = latestEntry(day) {
                pending[day] = Update(entry: entry, reportsFailure: true)
            }
        }
        failedDays.removeAll()
        showsFailure = false
        startWorker()
    }

    func dismissFailure() {
        showsFailure = false
    }

    func waitForUpdates() async {
        await worker?.value
    }

    private func startWorker() {
        guard worker == nil, !pending.isEmpty else { return }
        worker = Task {
            await processPendingUpdates()
            worker = nil
        }
    }

    private func processPendingUpdates() async {
        // In-flight writes finish before any newer write. Keep only the latest queued update for each day.
        while let day = pending.keys.min(), let update = pending.removeValue(forKey: day) {
            current = update
            let generation = self.generation
            do {
                try await write(update.entry)
            } catch {
                if current != nil, generation == self.generation, pending[day] == nil, update.reportsFailure {
                    failedDays.insert(day)
                    showsFailure = true
                }
            }
            current = nil
        }
    }
}
