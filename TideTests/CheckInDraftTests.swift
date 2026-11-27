import Testing
import TideShared
@testable import Tide

struct CheckInDraftTests {
    private let day = TideDay(utcDate(2026, 6, 15), in: TideDay.calendar.timeZone)

    @Test func completingDraftSavesEachMetricOnTheRequestedDay() throws {
        var draft = CheckInDraft(nil)
        #expect(draft.remaining == 5)

        draft[.mood] = 1
        draft[.energy] = 5
        draft[.irritability] = 4
        draft[.restedness] = 3
        draft[.sleep] = 0

        #expect(draft.remaining == 0)
        let entry = try #require(draft.entry(for: day, revision: 42))
        #expect(entry == CheckIn(day: day, mood: 1, energy: 5, irritability: 4,
                                 restedness: 3, sleep: 0, revision: 42))
        #expect(entry.id == day)
        #expect(CheckInDraft(entry) == draft)
    }

    @Test(arguments: Metric.allCases)
    func clearingAnyMetricPreventsSaving(_ metric: Metric) {
        var draft = CheckInDraft(makeCheckIn(on: day))
        draft[metric] = nil

        #expect(draft[metric] == nil)
        #expect(draft.remaining == 1)
        #expect(draft.entry(for: day, revision: 2) == nil)
    }

    @Test(arguments: [Metric.mood, .energy, .irritability], [0, 6])
    func rejectsScoresOutsideTheFivePointScale(_ metric: Metric, _ value: Int) {
        var draft = CheckInDraft(makeCheckIn(on: day))
        draft[metric] = value

        #expect(draft.entry(for: day, revision: 2) == nil)
    }

    @Test(arguments: [0, 5])
    func rejectsRestednessOutsideTheFourPointScale(_ value: Int) {
        let draft = CheckInDraft(makeCheckIn(on: day, restedness: value))
        #expect(draft.entry(for: day, revision: 2) == nil)
    }

    @Test(arguments: [-1, 1441])
    func rejectsSleepOutsideOneDay(_ minutes: Int) {
        var draft = CheckInDraft(makeCheckIn(on: day))
        draft[.sleep] = minutes
        #expect(draft.entry(for: day, revision: 2) == nil)
    }

    @Test func acceptsUpperBoundsForRestednessAndSleep() throws {
        let draft = CheckInDraft(makeCheckIn(on: day, restedness: 4, sleep: 1440))
        let entry = try #require(draft.entry(for: day, revision: 2))
        #expect(entry[.restedness] == 4)
        #expect(entry[.sleep] == 1440)
    }
}
