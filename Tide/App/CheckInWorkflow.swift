import TideShared

@MainActor
struct CheckInWorkflow {
    let store: CheckInStore
    var didSaveCheckIn: (@MainActor (TideDay) -> Void)?
    var refreshReminders: (@MainActor () -> Void)?
    var writeMood: (@MainActor (CheckIn) async throws -> Void)?

    func save(_ draft: CheckInDraft, on day: TideDay, today: TideDay, shareMood: Bool,
              onMoodShareFailure: @escaping @MainActor () -> Void) throws -> CheckInStore.SaveResult {
        let result = try store.save(draft, on: day, today: today)
        didSaveCheckIn?(day)

        // A mood-free edit can retry removal of a previously shared sample.
        if shareMood, result.entry.mood != nil || result.previousEntry != nil, let writeMood {
            Task {
                do {
                    try await writeMood(result.entry)
                } catch {
                    if result.entry.mood != nil || result.previousEntry?.mood != nil {
                        onMoodShareFailure()
                    }
                }
            }
        }
        return result
    }

    func refresh() -> TideDay {
        store.reload()
        let current = TideDay.today
        store.refreshWidget(on: current)
        refreshReminders?()
        return current
    }
}
