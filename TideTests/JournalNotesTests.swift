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

    @Test func keepsADismissalUntilTodaysCheckInShowsTheStretchHasEnded() throws {
        let entries = (-69...0).map { offset in
            makeCheckIn(on: today.adding(offset), mood: 4, energy: 3, irritability: 2,
                        restedness: 3, sleep: offset >= -6 ? 340 : 450)
        }
        let note = try #require(JournalNotes(entries: entries, today: today, dismissedKind: nil).candidate)
        #expect(JournalNoteDismissals.reconciledKind(dismissedKind: note.kind.rawValue,
                                                     candidate: nil, todaySaved: false) == note.kind.rawValue)
        #expect(JournalNoteDismissals.reconciledKind(dismissedKind: note.kind.rawValue,
                                                     candidate: note, todaySaved: true) == note.kind.rawValue)
        #expect(JournalNoteDismissals.reconciledKind(dismissedKind: note.kind.rawValue,
                                                     candidate: nil, todaySaved: true) == nil)
    }

    @Test func clearsADismissalWhenADifferentNoteIsCurrent() throws {
        let sleepEntries = (-69...0).map { offset in
            makeCheckIn(on: today.adding(offset), mood: 4, energy: 3, irritability: 2,
                        restedness: 3, sleep: offset >= -6 ? 340 : 450)
        }
        let sleepNote = try #require(JournalNoteEngine.currentNote(in: sleepEntries, through: today))
        let energyEntries = (-69...0).map { offset in
            makeCheckIn(on: today.adding(offset), mood: 4, energy: offset >= -6 ? 5 : 3, irritability: 2,
                        restedness: 3, sleep: offset >= -6 ? 320 : 450)
        }
        let energyNote = try #require(JournalNoteEngine.currentNote(in: energyEntries, through: today))
        #expect(energyNote.kind != sleepNote.kind)
        #expect(JournalNoteDismissals.reconciledKind(dismissedKind: sleepNote.kind.rawValue,
                                                     candidate: energyNote, todaySaved: true) == nil)
    }
}
