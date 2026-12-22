import Testing
import TideShared
@testable import Tide

struct JournalNotesTests {
    private let today = TideDay(utcDate(2026, 12, 22), in: .gmt)

    @Test func showsTheCurrentNoteUntilItIsDismissed() throws {
        let entries = (-69...0).map { offset in
            makeCheckIn(on: today.adding(offset), mood: 4, energy: 3, irritability: 2,
                        restedness: 3, sleep: offset >= -6 ? 340 : 450)
        }
        let visible = JournalNotes(entries: entries, today: today, dismissedKind: nil)
        let note = try #require(visible.visible)
        #expect(note.kind == .shorterSleepStillRested)

        let dismissed = JournalNotes(entries: entries, today: today, dismissedKind: note.kind.rawValue)
        #expect(dismissed.candidate?.kind == note.kind)
        #expect(dismissed.visible == nil)
    }

    @Test func staysQuietWhenTheJournalIsInsideTheUsualRange() {
        let entries = (-69...0).map { makeCheckIn(on: today.adding($0), mood: 4, restedness: 3, sleep: 450) }
        let notes = JournalNotes(entries: entries, today: today, dismissedKind: nil)
        #expect(notes.visible == nil)
        #expect(notes.candidate == nil)
    }
}
