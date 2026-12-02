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
