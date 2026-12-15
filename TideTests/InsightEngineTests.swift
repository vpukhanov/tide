import Testing
import TideShared
@testable import Tide

struct InsightEngineTests {
    private let today = TideDay(utcDate(2026, 6, 15), in: TideDay.calendar.timeZone)

    private func baseline(_ offsets: [Int] = Array(-27 ... -14)) -> [CheckIn] {
        offsets.map { makeCheckIn(on: today.adding($0)) }
    }

    @Test func suppressesInsightsWhenEitherWindowHasInsufficientCoverage() {
        let recent = (-13...0).map { makeCheckIn(on: today.adding($0), mood: 5) }
        let sparseRecent = [-13, -12, -6, -5, -4, -3, -2, -1, 0].map {
            makeCheckIn(on: today.adding($0), mood: 5)
        }

        let tooFewEarlier = baseline([-27, -24, -21, -18, -14]) + recent
        let clusteredEarlier = baseline(Array(-27 ... -22)) + recent
        #expect(InsightEngine.observations(in: tooFewEarlier, through: today).isEmpty)
        #expect(InsightEngine.observations(in: clusteredEarlier, through: today).isEmpty)
        #expect(InsightEngine.observations(in: baseline() + sparseRecent, through: today).isEmpty)
    }

    @Test func suppressesStaleInsightsAndIgnoresCheckInsAfterTheRequestedDay() {
        let recent = (-13 ... -4).map { makeCheckIn(on: today.adding($0), mood: 5) }
        let future = makeCheckIn(on: today.adding(1), mood: 5)
        let entries = baseline() + recent + [future]

        #expect(InsightEngine.observations(in: entries, through: today).isEmpty)
        #expect(InsightEngine.observations(in: entries, through: today.adding(-1)).map(\.id) == ["mood-higher"])
    }

    @Test func reportsAConsistentChangeWithItsComparisonDates() throws {
        let recent = (-13...0).map { makeCheckIn(on: today.adding($0), mood: 4, sleep: 421) }
        let entries = [makeCheckIn(on: today.adding(-28), mood: 1)] + baseline() + recent
            + [makeCheckIn(on: today.adding(1), mood: 1)]
        let findings = InsightEngine.observations(in: entries, through: today)

        #expect(findings.map(\.id) == ["mood-higher"])
        let insight = try #require(findings.first)
        #expect(insight.comparisonDays == today.adding(-27)...today)
    }

    @Test func suppressesChangesThatOnlyAppearInOneRecentWeek() {
        let recent = (-13...0).map { offset in
            makeCheckIn(on: today.adding(offset), mood: offset <= -7 ? 3 : 5)
        }

        #expect(InsightEngine.observations(in: baseline() + recent, through: today).isEmpty)
    }

    @Test func combinesChangesThatUsuallyAppearOnTheSameCheckIn() {
        let recent = (-13...0).map { makeCheckIn(on: today.adding($0), energy: 4, sleep: 420) }
        let findings = InsightEngine.observations(in: baseline() + recent, through: today)

        #expect(findings.map(\.id) == ["sleep-energy"])
    }

    @Test func reportsBothMoodAndRestednessPairingsBeforeSingleMetricChanges() {
        let earlier = (-27 ... -14).map { makeCheckIn(on: today.adding($0), restedness: 3) }
        let recent = (-13 ... 0).map {
            makeCheckIn(on: today.adding($0), mood: 2, energy: 2, irritability: 3, restedness: 3, sleep: 420)
        }
        let findings = InsightEngine.observations(in: earlier + recent, through: today)

        #expect(findings.map(\.id) == ["mood-energy", "sleep-restedness", "irritability-higher"])
        #expect(findings.map(\.metrics) == [[.mood, .energy], [.sleep, .restedness], [.irritability]])
    }

    @Test func reportsSeparateChangesWhenTheyRarelyCoincide() {
        let recent = (-13...0).enumerated().map { index, offset in
            makeCheckIn(on: today.adding(offset), energy: index % 7 >= 2 ? 4 : 3,
                        sleep: index % 7 < 5 ? 420 : 480)
        }

        let findings = InsightEngine.observations(in: baseline() + recent, through: today)
        #expect(findings.map(\.id) == ["energy-higher", "sleep-lower"])
    }

    @Test func detectsMoreVariableEnergyWhenTheMedianStaysTheSame() {
        let recent = (-13...0).map { offset in
            makeCheckIn(on: today.adding(offset), energy: offset.isMultiple(of: 2) ? 4 : 2)
        }
        let findings = InsightEngine.observations(in: baseline() + recent, through: today)

        #expect(findings.map(\.id) == ["energy-variability"])
    }

    @Test func comparesAnsweredMoodWithoutRequiringTheOtherMetrics() {
        let earlier = (-27 ... -14).map { CheckIn(day: today.adding($0), mood: 3, revision: 1) }
        let recent = (-13 ... 0).map { offset in
            let day = today.adding(offset)
            return offset.isMultiple(of: 2)
                ? CheckIn(day: day, mood: 5, revision: 1)
                : CheckIn(day: day, energy: 3, revision: 1)
        }

        #expect(InsightEngine.observations(in: earlier + recent, through: today).map(\.id) == ["mood-higher"])
    }

    @Test func unrelatedAnswersDoNotMakeStaleMoodAnswersRecent() {
        let recentMood = (-13 ... -4).map { CheckIn(day: today.adding($0), mood: 5, revision: 1) }
        let recentEnergy = (-3 ... 0).map { CheckIn(day: today.adding($0), energy: 3, revision: 1) }

        #expect(InsightEngine.observations(in: baseline() + recentMood + recentEnergy, through: today).isEmpty)
    }

    @Test func requiresEnoughCheckInsWithBothAnswersToReportAPairing() {
        let recent = (-13 ... 0).enumerated().map { index, offset in
            CheckIn(day: today.adding(offset), energy: index % 7 <= 3 ? 4 : nil,
                    sleep: index % 7 >= 3 ? 420 : nil, revision: 1)
        }

        let findings = InsightEngine.observations(in: baseline() + recent, through: today)

        #expect(findings.map(\.id) == ["energy-higher", "sleep-lower"])
    }
}
