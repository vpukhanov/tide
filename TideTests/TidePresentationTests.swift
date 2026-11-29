import Testing
import TideShared
@testable import Tide

struct TidePresentationTests {
    private let today = TideDay(utcDate(2026, 6, 15), in: .gmt)

    @Test func pendingRouteWaitsForSettingsToClose() {
        var presentation = TidePresentation(today: today)
        presentation.sheet = .settings

        let openedWhileSettingsVisible = presentation.openRequestedCheckIn(storeAvailable: true)
        #expect(!openedWhileSettingsVisible)
        #expect(presentation.sheet == .settings)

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
        #expect(!openedWhileUnavailable)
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
        #expect(!openedWhileReading)
        #expect(presentation.sheet == .readOnlyCheckIn(future))
    }
}
