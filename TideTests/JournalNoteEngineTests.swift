import Foundation
import Testing
import TideShared
@testable import Tide

struct JournalNoteEngineTests {
    private let today = TideDay(utcDate(2026, 12, 22), in: TideDay.calendar.timeZone)

    @Test func staysQuietWithoutASavedCheckInToday() {
        let entries = uniqued(usualJournal() + stretch(through: today.adding(-1), restedness: 3, sleep: 340))
            .filter { $0.day != today }
        #expect(JournalNoteEngine.currentNote(in: entries, through: today) == nil)
    }

    @Test func staysQuietUntilTheUsualRangeHasEnoughAnswers() {
        let sparse = (-15...0).map { makeCheckIn(on: today.adding($0), restedness: 3, sleep: $0 >= -6 ? 340 : 450) }
        #expect(JournalNoteEngine.currentNote(in: sparse, through: today) == nil)
    }

    @Test func staysQuietForOneUnusualDay() {
        var entries = usualJournal()
        entries.removeAll { $0.day == today }
        entries.append(makeCheckIn(on: today, restedness: 3, sleep: 340))
        #expect(JournalNoteEngine.currentNote(in: entries, through: today) == nil)
    }

    @Test func reportsShorterSleepWhileRestednessStaysHigh() throws {
        let note = try #require(JournalNoteEngine.currentNote(in: restedStretchJournal(), through: today))
        #expect(note.kind == .shorterSleepStillRested)
        #expect(note.stretch.lowerBound == today.adding(-6))
        #expect(note.stretch.upperBound == today)
        let body = JournalNoteCopy.body(for: note, locale: Locale(identifier: "en_US"))
        #expect(body.contains("mostly or completely rested"))
        #expect(body.contains("16 to 22 December"))
        #expect(!body.localizedCaseInsensitiveContains("bipolar"))
        #expect(!body.localizedCaseInsensitiveContains("mania"))
    }

    @Test func prefersShorterSleepAndHigherEnergyOverTheRestedPairing() throws {
        let entries = uniqued(usualJournal(energy: 3) + stretch(through: today, energy: 5, restedness: 4, sleep: 320))
        let note = try #require(JournalNoteEngine.currentNote(in: entries, through: today))
        #expect(note.kind == .shorterSleepHigherEnergy)
        let body = JournalNoteCopy.body(for: note, locale: Locale(identifier: "en_US"))
        #expect(body.contains("energy was closer to very energetic") || body.contains("energy was closer to energetic"))
        #expect(!body.contains("you also recorded energetic or very energetic"))
    }

    @Test func pairingCopyUsesTheRecordedStretchMedian() throws {
        let entries = uniqued(usualJournal(energy: 2) + stretch(through: today, energy: 3, restedness: 3, sleep: 320))
        let note = try #require(JournalNoteEngine.currentNote(in: entries, through: today))
        #expect(note.kind == .shorterSleepHigherEnergy)
        let body = JournalNoteCopy.body(for: note, locale: Locale(identifier: "en_US"))
        #expect(body.contains("energy was closer to moderate"))
        #expect(!body.contains("energetic or very energetic"))
    }

    @Test func reportsLongerSleepWithLowerEnergy() throws {
        let entries = uniqued(usualJournal(energy: 3) + stretch(through: today, energy: 2, restedness: 2, sleep: 560))
        let note = try #require(JournalNoteEngine.currentNote(in: entries, through: today))
        #expect(note.kind == .longerSleepLowerEnergy)
    }

    @Test func reportsLowerMoodWithLowerEnergy() throws {
        let entries = uniqued(usualJournal() + stretch(through: today, mood: 2, energy: 2))
        let note = try #require(JournalNoteEngine.currentNote(in: entries, through: today))
        #expect(note.kind == .lowerMoodLowerEnergy)
    }

    @Test func reportsHigherIrritabilityWithShorterSleep() throws {
        let entries = uniqued(usualJournal() + stretch(through: today, irritability: 4, restedness: 2, sleep: 340))
        let note = try #require(JournalNoteEngine.currentNote(in: entries, through: today))
        #expect(note.kind == .higherIrritabilityShorterSleep)
    }

    @Test func namesAnEarlierStretchByDatesOnly() throws {
        var entries = usualJournal()
        entries += stretch(through: today.adding(-40), restedness: 3, sleep: 340)
        entries += stretch(through: today, restedness: 3, sleep: 340)
        let note = try #require(JournalNoteEngine.currentNote(in: uniqued(entries), through: today))
        #expect(note.kind == .shorterSleepStillRested)
        #expect(note.earlierMatchCount >= 1)
        let earlier = try #require(note.mostRecentEarlierStretch)
        #expect(earlier.upperBound < today.adding(-6))
        let line = try #require(JournalNoteCopy.earlierLine(for: note, locale: Locale(identifier: "en_US")))
        #expect(line.contains("similar stretch") || line.contains("Similar stretches"))
        #expect(!line.localizedCaseInsensitiveContains("episode"))
    }

    @Test func hidesADismissedNoteUntilTheStretchEnds() throws {
        let note = try #require(JournalNoteEngine.currentNote(in: restedStretchJournal(), through: today))
        #expect(JournalNoteDismissals.visibleNote(note, dismissedKind: note.kind.rawValue) == nil)
        #expect(JournalNoteDismissals.visibleNote(note, dismissedKind: nil) == note)
    }

    @Test func ignoresAMedicationChangeWhenChoosingWhetherANoteAppears() {
        var entries = usualJournal()
        entries[entries.count - 3] = CheckIn(day: today.adding(-2), mood: 4, energy: 3, irritability: 2,
                                             restedness: 3, sleep: 450, medications: [], revision: 1)
        #expect(JournalNoteEngine.currentNote(in: entries, through: today) == nil)
    }

    @Test func mannWhitneySeparatesAClearShiftFromOrdinaryOverlap() {
        let baseline = Array(repeating: 450.0, count: 20)
        let stretch = Array(repeating: 340.0, count: 7)
        #expect(MannWhitney.twoSidedP(stretch: stretch, baseline: baseline) < 0.05)
        #expect(MannWhitney.twoSidedP(stretch: baseline, baseline: baseline) > 0.05)
    }

    private func usualJournal(energy: Int = 3) -> [CheckIn] {
        (-69...0).map { offset in
            makeCheckIn(on: today.adding(offset), mood: 4, energy: energy, irritability: 2,
                        restedness: 3, sleep: 450)
        }
    }

    private func restedStretchJournal() -> [CheckIn] {
        uniqued(usualJournal() + stretch(through: today, restedness: 3, sleep: 340))
    }

    private func stretch(through day: TideDay, mood: Int = 4, energy: Int = 3, irritability: Int = 2,
                         restedness: Int = 3, sleep: Int = 450) -> [CheckIn] {
        (-6...0).map {
            makeCheckIn(on: day.adding($0), mood: mood, energy: energy, irritability: irritability,
                        restedness: restedness, sleep: sleep)
        }
    }

    private func uniqued(_ entries: [CheckIn]) -> [CheckIn] {
        Dictionary(entries.map { ($0.day, $0) }, uniquingKeysWith: { _, latest in latest })
            .values.sorted { $0.day < $1.day }
    }
}
