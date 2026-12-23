import Foundation
import Testing
import TideShared
@testable import Tide

struct JournalNoteCopyTests {
    private let today = TideDay(utcDate(2026, 12, 22), in: TideDay.calendar.timeZone)
    private let russian = Locale(identifier: "ru_RU")
    private let english = Locale(identifier: "en_US")

    @Test func englishNoteUsesEnglishDatesAndDurations() throws {
        let note = try restedNote()
        let body = JournalNoteCopy.body(for: note, locale: english)
        #expect(body.contains("16 to 22 December"))
        #expect(body.contains("hours") || body.contains("hour"))
        #expect(body.contains("minutes") || body.contains("minute"))
        #expect(!body.contains("декабря"))
    }

    @Test func russianNoteUsesRussianCopyDatesAndDurations() throws {
        let note = try restedNote()
        var title = JournalNoteCopy.title(for: note.kind)
        title.locale = russian
        #expect(String(localized: title) == "Сон короче обычного")

        let body = JournalNoteCopy.body(for: note, locale: russian)
        #expect(body.contains("декабря"))
        #expect(body.contains("около 5 часов 40 минут"))
        #expect(body.contains("около 7 часов 30 минут"))
        #expect(!body.contains("December"))
        #expect(!body.localizedCaseInsensitiveContains("you recorded"))
        #expect(!body.contains("hours"))
        #expect(!body.contains("ближе к 7 часов"))

        let earlier = try #require(JournalNoteCopy.earlierLine(for: noteWithEarlierStretch(), locale: russian))
        #expect(earlier.hasPrefix("Похожий период уже есть в дневнике с "))
        #expect(!earlier.localizedCaseInsensitiveContains("similar stretch"))
    }

    @Test func russianSleepPhrasesUseGenitiveHourAndMinutePlurals() {
        #expect(JournalNoteCopy.sleepPhrase(60, locale: russian) == "1 часа")
        #expect(JournalNoteCopy.sleepPhrase(120, locale: russian) == "2 часов")
        #expect(JournalNoteCopy.sleepPhrase(300, locale: russian) == "5 часов")
        #expect(JournalNoteCopy.sleepPhrase(21 * 60, locale: russian) == "21 часа")
        #expect(JournalNoteCopy.sleepPhrase(1, locale: russian) == "1 минуты")
        #expect(JournalNoteCopy.sleepPhrase(2, locale: russian) == "2 минут")
        #expect(JournalNoteCopy.sleepPhrase(5, locale: russian) == "5 минут")
        #expect(JournalNoteCopy.sleepPhrase(21, locale: russian) == "21 минуты")
        #expect(JournalNoteCopy.sleepPhrase(61, locale: russian) == "1 часа 1 минуты")
    }

    private func restedNote() throws -> JournalNote {
        let entries = uniqued(usualJournal() + stretch(through: today, restedness: 3, sleep: 340))
        return try #require(JournalNoteEngine.currentNote(in: entries, through: today))
    }

    private func noteWithEarlierStretch() throws -> JournalNote {
        var entries = usualJournal()
        entries += stretch(through: today.adding(-40), restedness: 3, sleep: 340)
        entries += stretch(through: today, restedness: 3, sleep: 340)
        return try #require(JournalNoteEngine.currentNote(in: uniqued(entries), through: today))
    }

    private func usualJournal() -> [CheckIn] {
        (-69...0).map { offset in
            makeCheckIn(on: today.adding(offset), mood: 4, energy: 3, irritability: 2,
                        restedness: 3, sleep: 450)
        }
    }

    private func stretch(through day: TideDay, restedness: Int, sleep: Int) -> [CheckIn] {
        (-6...0).map {
            makeCheckIn(on: day.adding($0), mood: 4, energy: 3, irritability: 2,
                        restedness: restedness, sleep: sleep)
        }
    }

    private func uniqued(_ entries: [CheckIn]) -> [CheckIn] {
        Dictionary(entries.map { ($0.day, $0) }, uniquingKeysWith: { _, latest in latest })
            .values.sorted { $0.day < $1.day }
    }
}
