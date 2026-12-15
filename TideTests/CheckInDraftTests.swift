import Testing
import TideShared
@testable import Tide

struct CheckInDraftTests {
    private let day = TideDay(utcDate(2026, 6, 15), in: TideDay.calendar.timeZone)

    @Test func prefillPreservesSkippedAnswersAndMedicationChanges() throws {
        let medications = [Medication(name: "Medication A", amount: 5, unit: "mg")]
        let existing = CheckIn(day: day, mood: 4, medications: medications, revision: 1)
        let draft = CheckInDraft(existing, prefill: CheckInAnswers(energy: 2, sleep: 0))
        #expect(draft.hasChanges)
        #expect(draft.answers == CheckInAnswers(mood: 4, energy: 2, sleep: 0))
        #expect(Medication.sameList(draft.medications, medications))
        try draft.checkReplacements(against: existing)
        let repeated = CheckInDraft(existing, prefill: CheckInAnswers(mood: 4))
        #expect(!repeated.hasChanges)
        try repeated.checkReplacements(against: existing)
    }

    @Test func completingDraftSavesEachMetricOnTheRequestedDay() throws {
        var draft = CheckInDraft(nil)
        #expect(draft.answeredCount == 0)
        #expect(draft.canSave == false)

        draft[.mood] = 1
        draft[.energy] = 5
        draft[.irritability] = 4
        draft[.restedness] = 3
        draft[.sleep] = 0

        #expect(draft.answeredCount == 5)
        #expect(draft.canSave)
        let entry = try #require(draft.entry(for: day, revision: 42))
        #expect(entry == CheckIn(day: day, mood: 1, energy: 5, irritability: 4,
                                 restedness: 3, sleep: 0, revision: 42))
        #expect(CheckInDraft(entry) == draft)
    }

    @Test(arguments: Metric.allCases)
    func clearingOneMetricPreservesOtherAnswers(_ metric: Metric) throws {
        let original = makeCheckIn(on: day)
        var draft = CheckInDraft(original)
        draft[metric] = nil

        #expect(draft.answeredCount == 4)
        #expect(draft.canSave)
        let entry = try #require(draft.entry(for: day, revision: 2))
        #expect(entry[metric] == nil)
        for otherMetric in Metric.allCases where otherMetric != metric {
            #expect(entry[otherMetric] == original[otherMetric])
        }
    }

    @Test(arguments: Metric.allCases)
    func oneAnswerIsEnoughToSave(_ metric: Metric) throws {
        var draft = CheckInDraft(nil)
        draft[metric] = metric.validValues.lowerBound

        #expect(draft.answeredCount == 1)
        #expect(draft.canSave)
        let entry = try #require(draft.entry(for: day, revision: 2))
        #expect(entry[metric] == metric.validValues.lowerBound)
        #expect(CheckInDraft(entry) == draft)

        draft[metric] = nil
        #expect(draft.canSave == false)
        #expect(draft.entry(for: day, revision: 3) == nil)
    }

    @Test(arguments: [false, true])
    func restoringAnInheritedDoseClearsThePendingChange(_ reentered: Bool) {
        let inherited = Medication(name: "Medication A", amount: 5, unit: "mg")
        let changed = Medication(id: inherited.id, name: inherited.name, amount: 10, unit: inherited.unit)
        let restored = reentered ? Medication(name: inherited.name, amount: inherited.amount, unit: inherited.unit) : inherited
        var draft = CheckInDraft(nil)

        draft.setMedicationList([changed], inherited: [inherited])
        #expect(draft.canSave)
        #expect(draft.hasChanges)

        draft.setMedicationList([restored], inherited: [inherited])
        #expect(draft.medications == nil)
        #expect(draft.canSave == false)
        #expect(draft.hasChanges == false)

        draft.setMedicationList([], inherited: [inherited])
        #expect(draft.canSave)
        #expect(draft.entry(for: day, revision: 1)?.medications == [])
    }

    @Test func matchingInheritanceKeepsAnAlreadySavedMedicationBoundary() {
        let inherited = Medication(name: "Medication A", amount: 5, unit: "mg")
        let changed = Medication(id: inherited.id, name: inherited.name, amount: 10, unit: inherited.unit)
        var draft = CheckInDraft(CheckIn(day: day, medications: [changed], revision: 1))

        draft.setMedicationList([inherited], inherited: [inherited])

        #expect(draft.medications == [inherited])
        #expect(draft.canSave)
        #expect(draft.hasChanges)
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

    @Test(arguments: [Metric.mood, .energy, .irritability, .restedness])
    func everyValidLevelHasALabel(_ metric: Metric) {
        #expect(metric.validValues.count == metric.levels.count)
    }
}
