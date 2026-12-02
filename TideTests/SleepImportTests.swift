import HealthKit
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
        #expect(fixture.health.calls == [.status, .duration(fixture.day)])
    }

    @Test func openingNewEntryWithImportDisabledSkipsHealth() async {
        let fixture = Fixture()
        fixture.health.duration = 420

        await fixture.open()

        #expect(fixture.minutes == nil)
        #expect(fixture.health.calls.isEmpty)
    }

    @Test func openingExistingEntryKeepsItsSleepWithoutCheckingHealth() async {
        let fixture = Fixture(automaticallyImport: true)
        fixture.minutes = 390
        fixture.health.duration = 420

        await fixture.open(editing: true)

        #expect(fixture.minutes == 390)
        #expect(fixture.health.calls.isEmpty)
    }

    @Test func openingWithNoReadableDurationLeavesManualEntryAvailable() async {
        let fixture = Fixture(automaticallyImport: true)

        await fixture.open()

        #expect(fixture.minutes == nil)
        #expect(fixture.health.calls == [.status, .duration(fixture.day)])
    }

    @Test(arguments: [HKAuthorizationRequestStatus.shouldRequest, .unknown])
    func sleepIsOnlyReadWhenNoAuthorizationRequestIsNeeded(status: HKAuthorizationRequestStatus) async {
        let fixture = Fixture(status: status, automaticallyImport: true)

        await fixture.open()

        #expect(fixture.minutes == nil)
        #expect(fixture.health.calls == [.status])
    }

    @Test func manualDurationEnteredDuringImportTakesPriority() async {
        let fixture = Fixture(automaticallyImport: true)
        fixture.health.duration = 420
        fixture.health.onDurationRequest = { fixture.minutes = 390 }

        await fixture.open()
        fixture.health.onDurationRequest = nil

        #expect(fixture.minutes == 390)
        #expect(fixture.health.calls == [.status, .duration(fixture.day)])
    }

    @Test func aDurationClearedDuringImportStaysUnanswered() async {
        let fixture = Fixture(automaticallyImport: true)
        fixture.health.duration = 420
        fixture.health.onDurationRequest = { fixture.didEdit = true }

        await fixture.open()
        fixture.health.onDurationRequest = nil

        #expect(fixture.minutes == nil)
        #expect(fixture.health.calls == [.status, .duration(fixture.day)])
    }

    @Test func disablingImportDuringThePermissionCheckSkipsTheQueryUntilReenabled() async {
        let fixture = Fixture(automaticallyImport: true)
        fixture.health.duration = 420
        fixture.health.onStatusRequest = { fixture.automaticallyImport = false }

        await fixture.open()
        fixture.health.onStatusRequest = nil

        #expect(fixture.minutes == nil)
        #expect(fixture.health.calls == [.status])

        fixture.automaticallyImport = true
        await fixture.open()

        #expect(fixture.minutes == 420)
        #expect(fixture.health.calls == [.status, .status, .duration(fixture.day)])
    }

    @Test(.timeLimit(.minutes(1)))
    func aReplacementImportDoesNotWaitForTheCancelledHealthQuery() async throws {
        let fixture = Fixture(automaticallyImport: true)
        fixture.health.duration = 420
        let (started, start) = AsyncStream.makeStream(of: CheckedContinuation<Void, Never>.self)
        fixture.health.onDurationRequest = { [health = fixture.health] in
            health.onDurationRequest = nil
            await withCheckedContinuation { continuation in
                start.yield(continuation)
                start.finish()
            }
        }
        let cancelledImport = Task { await fixture.open() }
        var attempts = started.makeAsyncIterator()
        let originalQuery = try #require(await attempts.next())

        cancelledImport.cancel()
        fixture.health.duration = 450
        await fixture.open()
        #expect(fixture.minutes == 450)

        originalQuery.resume()
        await cancelledImport.value
        #expect(fixture.minutes == 450)
        #expect(fixture.health.calls == [.status, .duration(fixture.day), .status, .duration(fixture.day)])
    }

    @MainActor
    private final class Fixture {
        let day: TideDay
        let health: StubHealthAccess
        let sleepImport: SleepImport
        var automaticallyImport: Bool
        var minutes: Int?
        var didEdit = false

        init(status: HKAuthorizationRequestStatus = .unnecessary, automaticallyImport: Bool = false) {
            day = TideDay(utcDate(2026, 6, 15), in: .gmt)
            health = StubHealthAccess(status: status)
            sleepImport = SleepImport(day: day, health: health)
            self.automaticallyImport = automaticallyImport
        }

        func open(editing: Bool = false) async {
            if let duration = await sleepImport.importIfNeeded(whileEligible: {
                self.automaticallyImport && !editing && !self.didEdit && self.minutes == nil
            }) {
                minutes = duration
            }
        }
    }

    @MainActor
    private final class StubHealthAccess: SleepHealthAccess {
        enum Call: Equatable {
            case status, duration(TideDay)
        }

        let status: HKAuthorizationRequestStatus
        var duration: Int?
        var onStatusRequest: (() -> Void)?
        var onDurationRequest: (@MainActor () async -> Void)?
        private(set) var calls: [Call] = []

        init(status: HKAuthorizationRequestStatus) {
            self.status = status
        }

        func sleepAccessRequestStatus() async throws -> HKAuthorizationRequestStatus {
            calls.append(.status)
            onStatusRequest?()
            return status
        }

        func sleepMinutes(for day: TideDay) async throws -> Int? {
            calls.append(.duration(day))
            let duration = duration
            await onDurationRequest?()
            return duration
        }
    }
}
