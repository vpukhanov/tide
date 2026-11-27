import HealthKit
import SwiftUI
import Testing
import TideShared
@testable import Tide

@MainActor
struct SleepImportTests {
    @Test func openingNewEntryFillsSleepForItsDateOnlyOnce() async {
        let fixture = Fixture(automaticallyImport: true)
        fixture.health.duration = 420

        await fixture.open()
        await fixture.open()

        #expect(fixture.minutes == 420)
        #expect(fixture.sleepImport.feedback == .imported)
        #expect(!fixture.sleepImport.canRequestSleepAccess)
        #expect(fixture.health.calls == [.status, .duration(fixture.day)])
    }

    @Test func openingNewEntryWithImportDisabledSkipsHealthData() async {
        let fixture = Fixture()
        fixture.health.duration = 420

        await fixture.open()

        #expect(fixture.minutes == nil)
        #expect(!fixture.sleepImport.canRequestSleepAccess)
        #expect(fixture.health.calls == [.status])
    }

    @Test func openingExistingEntryKeepsItsSleepWithoutLookingUpDuration() async {
        let fixture = Fixture(automaticallyImport: true)
        fixture.minutes = 390
        fixture.health.duration = 420

        await fixture.open(editing: true)

        #expect(fixture.minutes == 390)
        #expect(!fixture.sleepImport.canRequestSleepAccess)
        #expect(fixture.health.calls == [.status])
    }

    @Test func openingWithNoReadableDurationLeavesManualEntryAvailable() async {
        let fixture = Fixture(automaticallyImport: true)

        await fixture.open()

        #expect(fixture.minutes == nil)
        #expect(fixture.sleepImport.feedback == nil)
        #expect(!fixture.sleepImport.canRequestSleepAccess)
        #expect(fixture.health.calls == [.status, .duration(fixture.day)])
    }

    @Test(arguments: [false, true])
    func offersFirstPermissionPromptWithoutReadingData(automaticallyImport: Bool) async {
        let fixture = Fixture(status: .shouldRequest, automaticallyImport: automaticallyImport)
        fixture.health.duration = 420

        await fixture.open()

        #expect(fixture.sleepImport.canRequestSleepAccess)
        #expect(fixture.minutes == nil)
        #expect(fixture.health.calls == [.status])
    }

    @Test func unknownRequestStatusSkipsPromptAndImport() async {
        let fixture = Fixture(status: .unknown, automaticallyImport: true)

        await fixture.open()

        #expect(!fixture.sleepImport.canRequestSleepAccess)
        #expect(fixture.minutes == nil)
        #expect(fixture.health.calls == [.status])
    }

    @Test func readableSampleEnablesImportAndFillsTheSelectedDate() async {
        let fixture = Fixture(status: .shouldRequest)
        fixture.health.hasSample = true
        fixture.health.duration = 420

        await fixture.open()
        await fixture.request()

        #expect(fixture.automaticallyImport)
        #expect(fixture.minutes == 420)
        #expect(fixture.sleepImport.feedback == .imported)
        #expect(!fixture.sleepImport.canRequestSleepAccess)
        #expect(fixture.health.calls == [.status, .request, .sample, .duration(fixture.day)])
    }

    @Test func confirmedLimitedAccessEnablesImportEvenWithoutADuration() async {
        let fixture = Fixture(status: .shouldRequest)
        fixture.health.hasLimitedAccess = true

        await fixture.open()
        await fixture.request()

        #expect(fixture.automaticallyImport)
        #expect(fixture.minutes == nil)
        #expect(fixture.sleepImport.feedback == .noSleep)
        #expect(!fixture.sleepImport.canRequestSleepAccess)
        #expect(fixture.health.calls == [.status, .request, .sample, .limitedAccess, .duration(fixture.day)])
    }

    @Test(arguments: [false, true])
    func inconclusiveReadAccessKeepsThePreferenceAndHidesThePrompt(automaticallyImport: Bool) async {
        let fixture = Fixture(status: .shouldRequest, automaticallyImport: automaticallyImport)

        await fixture.open()
        await fixture.request()
        await fixture.request()

        #expect(fixture.automaticallyImport == automaticallyImport)
        #expect(fixture.minutes == nil)
        #expect(fixture.sleepImport.feedback == nil)
        #expect(!fixture.sleepImport.canRequestSleepAccess)
        #expect(fixture.health.calls == [.status, .request, .sample, .limitedAccess])
    }

    @Test func requestingAccessWhileEditingKeepsTheSavedDuration() async {
        let fixture = Fixture(status: .shouldRequest)
        fixture.minutes = 390
        fixture.health.hasSample = true
        fixture.health.duration = 420

        await fixture.open(editing: true)
        await fixture.request(editing: true)

        #expect(fixture.automaticallyImport)
        #expect(fixture.minutes == 390)
        #expect(!fixture.sleepImport.canRequestSleepAccess)
        #expect(fixture.health.calls == [.status, .request, .sample])
    }

    @Test func failedPermissionRequestLeavesTheButtonAvailableForRetry() async {
        let fixture = Fixture(status: .shouldRequest)
        fixture.health.permissionRequestError = .permissionRequestFailed

        await fixture.open()
        await fixture.request()

        #expect(fixture.sleepImport.canRequestSleepAccess)
        #expect(!fixture.sleepImport.requestingSleepAccess)
        #expect(fixture.sleepImport.feedback == .failed)
        #expect(!fixture.automaticallyImport)
        #expect(fixture.health.calls == [.status, .request])
    }

    @Test func manualDurationEnteredDuringImportTakesPriority() async {
        let fixture = Fixture(automaticallyImport: true)
        fixture.health.duration = 420
        fixture.health.onDurationRequest = { fixture.minutes = 390 }

        await fixture.open()
        fixture.health.onDurationRequest = nil

        #expect(fixture.minutes == 390)
        #expect(fixture.sleepImport.feedback == nil)
        #expect(fixture.health.calls == [.status, .duration(fixture.day)])
    }

    @MainActor
    private final class Fixture {
        let day: TideDay
        let health: StubHealthAccess
        let sleepImport: SleepImport
        var automaticallyImport: Bool
        var minutes: Int?

        init(status: HKAuthorizationRequestStatus = .unnecessary, automaticallyImport: Bool = false) {
            day = TideDay(utcDate(2026, 6, 15), in: .gmt)
            health = StubHealthAccess(status: status)
            sleepImport = SleepImport(day: day, health: health)
            self.automaticallyImport = automaticallyImport
        }

        func open(editing: Bool = false) async {
            await sleepImport.prepare(automaticallyImport: preference, newEntrySleep: editing ? nil : sleep)
        }

        func request(editing: Bool = false) async {
            await sleepImport.request(automaticallyImport: preference, newEntrySleep: editing ? nil : sleep)
        }

        private var preference: Binding<Bool> {
            Binding(get: { self.automaticallyImport }, set: { self.automaticallyImport = $0 })
        }

        private var sleep: Binding<Int?> {
            Binding(get: { self.minutes }, set: { self.minutes = $0 })
        }
    }

    @MainActor
    private final class StubHealthAccess: SleepHealthAccess {
        enum Call: Equatable {
            case status, request, sample, limitedAccess, duration(TideDay)
        }

        enum Failure: Error {
            case permissionRequestFailed
        }

        let status: HKAuthorizationRequestStatus
        var hasSample = false
        var hasLimitedAccess = false
        var duration: Int?
        var permissionRequestError: Failure?
        var onDurationRequest: (() -> Void)?
        private(set) var calls: [Call] = []

        init(status: HKAuthorizationRequestStatus) {
            self.status = status
        }

        func sleepAccessRequestStatus() async throws -> HKAuthorizationRequestStatus {
            calls.append(.status)
            return status
        }

        func requestSleepAccess() async throws {
            calls.append(.request)
            if let permissionRequestError { throw permissionRequestError }
        }

        func hasReadableSleepSample() async throws -> Bool {
            calls.append(.sample)
            return hasSample
        }

        func hasLimitedSleepReadAccess() async throws -> Bool {
            calls.append(.limitedAccess)
            return hasLimitedAccess
        }

        func sleepMinutes(for day: TideDay) async throws -> Int? {
            calls.append(.duration(day))
            onDurationRequest?()
            return duration
        }
    }
}
