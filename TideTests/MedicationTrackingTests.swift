import Foundation
import SwiftData
import Testing
import TideShared
@testable import Tide

@MainActor
struct MedicationTrackingTests {
    private let today = TideDay(utcDate(2026, 6, 15), in: TideDay.calendar.timeZone)
    private let firstDose = Medication(name: "Medication A", amount: 5, unit: "mg")
    private let secondMedication = Medication(name: "Medication B", amount: 1, unit: "tablet")

    @Test func timelineCarriesForwardAndRecomputesTheNextChangeAfterBackdating() {
        let baseline = today.adding(-8)
        let backdated = today.adding(-4)
        let changed = today.adding(-2)
        let intermediateDose = Medication(id: firstDose.id, name: firstDose.name, amount: 7.5, unit: firstDose.unit)
        let newDose = Medication(id: firstDose.id, name: firstDose.name, amount: 10, unit: firstDose.unit)

        let timeline = MedicationTimeline(entries: [
            CheckIn(day: today, medications: [], revision: 4),
            CheckIn(day: changed, medications: [newDose, secondMedication], revision: 2),
            CheckIn(day: baseline, medications: [firstDose], revision: 1),
            CheckIn(day: backdated, medications: [intermediateDose], revision: 3),
        ])

        #expect(timeline.previousList(on: baseline) == nil)
        #expect(timeline.event(on: baseline)?.isBaseline == true)
        #expect(timeline.previousList(on: backdated) == [firstDose])
        #expect(timeline.event(on: changed)?.changes == [
            .changed(previous: intermediateDose, current: newDose), .added(secondMedication),
        ])
        #expect(timeline.event(on: changed.adding(1)) == nil)
        #expect(timeline.previousList(on: today) == [newDose, secondMedication])
        #expect(timeline.event(on: today)?.changes == [.stopped(newDose), .stopped(secondMedication)])
        #expect(timeline.previousList(on: today.adding(1)) == [])
    }

    @Test func unchangedListsDoNotCreateMarkersAndTheirSavedBoundariesStillApply() {
        let baseline = today.adding(-2)
        let boundary = today.adding(-1)
        let original = CheckIn(day: baseline, medications: [firstDose, secondMedication], revision: 1)
        let reordered = CheckIn(day: boundary, medications: [secondMedication, firstDose], revision: 2)

        let originalTimeline = MedicationTimeline(entries: [original, reordered])
        #expect(originalTimeline.events.map(\.day) == [baseline])

        let corrected = CheckIn(day: baseline, medications: [firstDose], revision: 3)
        let correctedTimeline = MedicationTimeline(entries: [corrected, reordered])
        #expect(correctedTimeline.previousList(on: today) == [secondMedication, firstDose])
        #expect(correctedTimeline.event(on: boundary)?.changes == [.added(secondMedication)])
    }

    @Test func backdatingTheSameMedicationDoesNotMarkTheOriginalDayAsAChange() {
        let baseline = today.adding(-2)
        let originalDay = today.adding(-1)
        let earlierDose = Medication(name: firstDose.name, amount: firstDose.amount, unit: firstDose.unit)
        let timeline = MedicationTimeline(entries: [
            CheckIn(day: originalDay, medications: [firstDose], revision: 1),
            CheckIn(day: baseline, medications: [earlierDose], revision: 2),
        ])

        #expect(timeline.events.map(\.day) == [baseline])
        #expect(timeline.event(on: originalDay) == nil)
        #expect(timeline.previousList(on: today) == [firstDose])
    }

    @Test func independentMatchesConsumeOnePreviousRowWithoutHidingChangesToSharedIDs() {
        let baseline = today.adding(-1)
        let firstDuplicate = Medication(name: firstDose.name, amount: firstDose.amount, unit: firstDose.unit)
        let secondDuplicate = Medication(name: firstDose.name, amount: firstDose.amount, unit: firstDose.unit)
        let independentMatch = Medication(name: firstDose.name, amount: firstDose.amount, unit: firstDose.unit)
        let newDose = Medication(id: firstDose.id, name: firstDose.name, amount: 10, unit: firstDose.unit)
        let timeline = MedicationTimeline(entries: [
            CheckIn(day: baseline, medications: [firstDose, firstDuplicate, secondDuplicate], revision: 1),
            CheckIn(day: today, medications: [independentMatch, newDose, secondMedication], revision: 2),
        ])

        #expect(timeline.event(on: today)?.changes == [
            .changed(previous: firstDose, current: newDose), .added(secondMedication), .stopped(secondDuplicate),
        ])
    }

    @Test func aMetricOnlyEditPreservesTheSnapshotSavedWhileItsEditorWasOpen() throws {
        let container = try makeContainer()
        let store = CheckInStore(makeContainer: { container })
        let otherStore = CheckInStore(makeContainer: { container })
        var seed = CheckInDraft(nil)
        seed[.mood] = 2
        _ = try store.save(seed, on: today, today: today)
        var openDraft = CheckInDraft(store[today])
        otherStore.reload()
        var concurrentDraft = CheckInDraft(otherStore[today])
        concurrentDraft.medications = [firstDose]
        _ = try otherStore.save(concurrentDraft, on: today, today: today)

        openDraft[.mood] = 4
        let stored = try store.save(openDraft, on: today, today: today).entry

        #expect(stored.mood == 4)
        #expect(stored.medications == [firstDose])
    }

    @Test func savingAnUnchangedListOmitsTheNewSnapshot() throws {
        let container = try makeContainer()
        let store = CheckInStore(makeContainer: { container })
        var baseline = CheckInDraft(nil)
        baseline.medications = [firstDose, secondMedication]
        _ = try store.save(baseline, on: today.adding(-1), today: today)
        var sameList = CheckInDraft(nil)
        sameList[.energy] = 3
        sameList.medications = [secondMedication, firstDose]
        let saved = try store.save(sameList, on: today, today: today).entry

        #expect(saved.medications == nil)
        #expect(saved.energy == 3)
        #expect(MedicationTimeline(entries: store.entries).previousList(on: today) == [firstDose, secondMedication])
    }

    @Test func deletingJournalAnswersRetainsAnEmptyMedicationSnapshotAndRejectsOlderOfflineCopies() throws {
        let container = try makeContainer()
        let store = CheckInStore(makeContainer: { container })
        var baseline = CheckInDraft(nil)
        baseline.medications = [firstDose]
        _ = try store.save(baseline, on: today.adding(-1), today: today)
        var stopped = CheckInDraft(nil)
        stopped[.mood] = 3
        stopped.medications = []
        let saved = try store.save(stopped, on: today, today: today).entry

        try store.delete(on: today, contents: .checkIn)
        try store.delete(on: today, contents: .checkIn)
        let imported = ModelContext(container)
        imported.insert(try CheckInRecord(CheckIn(day: today, mood: 5, revision: saved.revision + 10_000)))
        try imported.save()
        store.reload()

        #expect(store[today]?.answers.isEmpty == true)
        #expect(store[today]?.medications == [])
        #expect(MedicationTimeline(entries: store.entries).event(on: today)?.changes == [.stopped(firstDose)])

        try store.delete(on: today, contents: .medications)
        #expect(store[today] == nil)
        #expect(MedicationTimeline(entries: store.entries).previousList(on: today.adding(1)) == [firstDose])
    }

    @Test func medicationOnlySaveDoesNotSelectAnInsightButFirstMetricSaveDoes() throws {
        let container = try makeContainer()
        let store = CheckInStore(makeContainer: { container })
        var calls = 0
        let selectHighlight: ([CheckIn], Set<String>) -> TideInsight? = { _, _ in
            calls += 1
            return nil
        }
        var medicationOnly = CheckInDraft(nil)
        medicationOnly.medications = [firstDose]
        let saved = try store.save(medicationOnly, on: today, today: today, selectHighlight: selectHighlight)
        #expect(calls == 0)
        #expect(saved.entry.answers.isEmpty)

        var withMetric = CheckInDraft(saved.entry)
        withMetric[.mood] = 3
        _ = try store.save(withMetric, on: today, today: today, selectHighlight: selectHighlight)
        _ = try store.save(withMetric, on: today, today: today, selectHighlight: selectHighlight)
        #expect(calls == 1)
    }

    private func makeContainer() throws -> ModelContainer {
        let schema = CheckInStore.schema
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        return try ModelContainer(for: schema, configurations: configuration)
    }
}
