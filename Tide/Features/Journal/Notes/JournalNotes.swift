import TideShared

struct JournalNotes {
    let candidate: JournalNote?
    let visible: JournalNote?

    init(entries: [CheckIn], today: TideDay, dismissedKind: String?) {
        candidate = JournalNoteEngine.currentNote(in: entries, through: today)
        visible = JournalNoteDismissals.visibleNote(candidate, dismissedKind: dismissedKind)
    }
}
