import Testing
import TideShared
@testable import Tide

struct TidePresentationTests {
    private let today = TideDay(utcDate(2026, 6, 15), in: .gmt)

    @Test(arguments: [TidePresentation.Sheet.settings, .historyMonth])
    func pendingRouteWaitsForTheOtherSheetToClose(_ sheet: TidePresentation.Sheet) {
        var presentation = TidePresentation(today: today)
        presentation.sheet = sheet

        let openedWhileOtherSheetVisible = presentation.openRequestedCheckIn(storeAvailable: true)
        #expect(openedWhileOtherSheetVisible == false)
        #expect(presentation.sheet == sheet)

        presentation.sheet = nil
        let openedAfterDismissal = presentation.openRequestedCheckIn(storeAvailable: true)
        #expect(openedAfterDismissal)
        #expect(presentation.sheet == .editor(today))
        let alreadyOpen = presentation.openRequestedCheckIn(storeAvailable: true)
        #expect(alreadyOpen)
    }

    @Test func pendingRouteUsesTheNewDayAfterTheStoreRecovers() {
        var presentation = TidePresentation(today: today)
        presentation.highlightedInsightID = "mood-higher"

        let openedWhileUnavailable = presentation.openRequestedCheckIn(storeAvailable: false)
        #expect(openedWhileUnavailable == false)
        #expect(presentation.sheet == nil)
        presentation.updateDay(today.adding(1))

        #expect(presentation.highlightedInsightID == nil)
        let openedAfterRecovery = presentation.openRequestedCheckIn(storeAvailable: true)
        #expect(openedAfterRecovery)
        #expect(presentation.sheet == .editor(today.adding(1)))
    }

    @Test @MainActor func pendingPrefillSurvivesOtherRequestsAndRollover() throws {
        let route = CheckInRoute()
        let yesterday = today.adding(-1)
        let answers = CheckInAnswers(energy: 2, sleep: 440)
        try route.requestOpen(on: yesterday, answers: answers)
        try route.requestOpen(on: yesterday, answers: answers)
        route.requestOpen()
        #expect(throws: (any Error).self) { try route.requestOpen(on: today) }
        let request = try #require(route.pending)
        #expect(request == .day(yesterday, answers: answers))

        var presentation = TidePresentation(today: today)
        let unavailable = presentation.openRequestedCheckIn(request, storeAvailable: false)
        #expect(!unavailable)
        presentation.updateDay(today.adding(1))
        let recovered = presentation.openRequestedCheckIn(request, storeAvailable: true)
        #expect(recovered)
        #expect(presentation.sheet == .editor(yesterday, prefill: answers))
        route.consumeOpenRequest()
        #expect(route.pending == nil)
        route.requestOpen()
        #expect(route.pending == .today)
    }

    @Test func prefillWaitsForExistingDraftEvenOnTheSameDay() {
        var presentation = TidePresentation(today: today)
        presentation.openCheckIn(on: today)
        let answers = CheckInAnswers(mood: 4)
        let request = CheckInRoute.Request.day(today, answers: answers)
        let whileEditing = presentation.openRequestedCheckIn(request, storeAvailable: true)
        #expect(!whileEditing)
        #expect(presentation.sheet == .editor(today))

        presentation.sheet = nil
        let opened = presentation.openRequestedCheckIn(request, storeAvailable: true)
        #expect(opened)
        #expect(presentation.sheet == .editor(today, prefill: answers))
        let repeatedOpen = presentation.openRequestedCheckIn(.day(today), storeAvailable: true)
        #expect(repeatedOpen)
        let repeatedPrefill = presentation.openRequestedCheckIn(request, storeAvailable: true)
        #expect(repeatedPrefill)
        #expect(presentation.sheet == .editor(today, prefill: answers))
    }

    @Test func pendingRequestForADayNowInTheFutureIsReadOnly() {
        var presentation = TidePresentation(today: today)
        let request = CheckInRoute.Request.day(today)
        presentation.updateDay(today.adding(-1))
        let opened = presentation.openRequestedCheckIn(request, storeAvailable: true)
        #expect(opened)
        #expect(presentation.sheet == .readOnlyCheckIn(today))
    }

    @Test func openingAFutureRecordPresentsReadOnlyDetails() {
        let future = today.adding(1)
        var presentation = TidePresentation(today: today)
        presentation.openCheckIn(on: future)

        #expect(presentation.sheet == .readOnlyCheckIn(future))
        let openedWhileReading = presentation.openRequestedCheckIn(storeAvailable: true)
        #expect(openedWhileReading == false)
        #expect(presentation.sheet == .readOnlyCheckIn(future))
    }
}
