import TideShared

@MainActor
struct CheckInWorkflow {
    let store: CheckInStore
    private let didSaveCheckIn: (@MainActor (TideDay) -> Void)?
    private let refreshReminders: (@MainActor () -> Void)?
    private let publishWidgetState: (@MainActor (TideDay, Bool) -> Void)?
    private let moodSharing: MoodSharing?

    init(store: CheckInStore,
         didSaveCheckIn: (@MainActor (TideDay) -> Void)? = nil,
         refreshReminders: (@MainActor () -> Void)? = nil,
         publishWidgetState: (@MainActor (TideDay, Bool) -> Void)? = nil,
         writeMood: (@MainActor (CheckIn) async throws -> Void)? = nil) {
        self.store = store
        self.didSaveCheckIn = didSaveCheckIn
        self.refreshReminders = refreshReminders
        self.publishWidgetState = publishWidgetState
        self.moodSharing = writeMood.map { MoodSharing(write: $0) }
    }

    var moodShareFailed: Bool { moodSharing?.showsFailure ?? false }

    func save(_ draft: CheckInDraft, on day: TideDay, today: TideDay, shareMood: Bool) throws -> CheckInStore.SaveResult {
        setMoodSharingEnabled(shareMood)
        let result = try store.save(draft, on: day, today: today) { entries, shownIDs in
            NewCheckInInsight.select(from: entries, through: today, shownIDs: shownIDs)
        }
        publishWidgetState?(today, store[today] != nil)
        didSaveCheckIn?(day)
        moodSharing?.enqueue(result.entry, previous: result.previousEntry)
        return result
    }

    func delete(on day: TideDay, today: TideDay, contents: CheckInStore.DeleteContents = .checkIn) throws {
        try store.delete(on: day, contents: contents)
        if contents == .checkIn { moodSharing?.discard(on: day) }
        publishWidgetState?(today, store[today] != nil)
        refreshReminders?()
    }

    func refresh(on day: TideDay) {
        store.reload()
        if !store.loadFailed { publishWidgetState?(day, store[day] != nil) }
        refreshReminders?()
    }

    func setMoodSharingEnabled(_ enabled: Bool) {
        moodSharing?.setEnabled(enabled)
    }

    func retryMoodSharing(shareMood: Bool) {
        setMoodSharingEnabled(shareMood)
        guard !store.loadFailed else { return }
        moodSharing?.retry { store[$0] }
    }

    func dismissMoodShareFailure() {
        moodSharing?.dismissFailure()
    }

    func waitForMoodSharing() async {
        await moodSharing?.waitForUpdates()
    }
}
