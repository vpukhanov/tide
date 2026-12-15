import AppIntents
import Foundation
import Testing
import TideShared
@testable import Tide

@MainActor
struct CheckInIntentTests {
    private let today = TideDay(utcDate(2026, 6, 15), in: .gmt)

    @Test func partialDraftOnlyCarriesSpokenFields() throws {
        let route = CheckInRoute()
        let intent = PrepareCheckInIntent()
        intent.sleep = .seconds(440 * 60)
        intent.energy = .low
        try intent.prepare(on: today, route: route)
        #expect(route.pending == .day(today, answers: CheckInAnswers(energy: 2, sleep: 440)))
    }

    @Test func explicitWakingDayAndAllRatingScalesArePreserved() throws {
        let route = CheckInRoute()
        let intent = PrepareCheckInIntent()
        let yesterday = today.adding(-1)
        intent.date = yesterday.date(hour: 12)
        intent.sleep = .zero
        intent.mood = .pleasant
        intent.energy = .veryEnergetic
        intent.restedness = .completely
        intent.irritability = DailyIrritability.none
        try intent.prepare(on: today, route: route)
        let answers = CheckInAnswers(mood: 4, energy: 5, irritability: 1, restedness: 4, sleep: 0)
        #expect(route.pending == .day(yesterday, answers: answers))
    }

    @Test(arguments: [Duration.seconds(-60), .milliseconds(500), .seconds(61), .seconds(1441 * 60)])
    func invalidSleepDoesNotPartiallyApplyOtherAnswers(_ value: Duration) {
        let route = CheckInRoute()
        let intent = PrepareCheckInIntent()
        intent.sleep = value
        intent.energy = .low
        #expect(throws: CheckInInputError.invalidSleep) { try intent.prepare(on: today, route: route) }
        #expect(route.pending == nil)
    }

    @Test func emptyOrFutureDraftDoesNotOpenTheEditor() {
        let route = CheckInRoute()
        let intent = PrepareCheckInIntent()
        #expect(throws: CheckInInputError.missingAnswers) { try intent.prepare(on: today, route: route) }
        intent.mood = .neutral
        intent.date = today.adding(1).date(hour: 12)
        #expect(throws: CheckInInputError.futureDay) { try intent.prepare(on: today, route: route) }
        #expect(route.pending == nil)
    }

    @available(iOS 27.3, *)
    @Test func allJournalActionsAreAuthenticatedSiriTools() {
        let actions: [any ToolIntent.Type] = [
            OpenCheckInIntent.self, OpenYesterdayIntent.self, OpenCheckInOnDateIntent.self,
            CheckInStatusIntent.self, PrepareCheckInIntent.self, GetTrendIntent.self
        ]
        for action in actions {
            let discoverable = action.isDiscoverable
            #expect(discoverable)
            #expect(action.description != nil)
            #expect(action.authenticationPolicy == .requiresLocalDeviceAuthentication)
        }
    }
}
