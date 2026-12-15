#if DEBUG && !targetEnvironment(simulator) && canImport(SiriEvaluations)
import Foundation
import SiriEvaluations
import Testing

@available(iOS 27.3, *)
private struct TideSiriEvaluation: Evaluation {
    let name = "Tide check-ins"

    var dataset: SiriScenarioLoader {
        SiriScenarioLoader {
            for phrase in ["Check in with Tide", "Open my check-in in Tide"] {
                SiriScenario {
                    UserTurn(phrase) {
                        Calls { tide.intents["OpenCheckInIntent"] }
                        Calls(.disallowed) { tide.intents["PrepareCheckInIntent"] }
                    }
                }
            }
            SiriScenario {
                UserTurn("Open yesterday's check-in in Tide") {
                    Calls { tide.intents["OpenYesterdayIntent"] }
                }
            }
            SiriScenario {
                UserTurn("Open my Tide check-in for July 10, 2024") {
                    Calls { tide.intents["OpenCheckInOnDateIntent"].expect(date: .notNil) }
                }
            }
            SiriScenario {
                UserTurn("Did I check in today in Tide?") {
                    Calls { tide.intents["CheckInStatusIntent"] }
                    Calls(.disallowed) {
                        tide.intents["OpenCheckInIntent"]
                        tide.intents["PrepareCheckInIntent"]
                    }
                }
            }
            SiriScenario {
                UserTurn("How has my energy been lately in Tide?") {
                    Calls { tide.intents["GetTrendIntent"].expect(metric: .notNil) }
                }
            }
            SiriScenario {
                UserTurn("In Tide I slept seven hours twenty minutes and my energy was low") {
                    Calls { tide.intents["PrepareCheckInIntent"].expect(sleep: .notNil, energy: .notNil) }
                }
            }
        }
    }

    var evaluators: Evaluators { SiriExpectationEvaluator() }

    func subject(from sample: SiriScenario) async throws -> SiriScenarioSubject {
        try await MainActor.run { _ = try launchSampleJournal() }
        return try await SiriService.run(scenario: sample)
    }

    func aggregateMetrics(using aggregator: inout MetricsAggregator) {
        Self.computeSiriMetrics(into: &aggregator)
    }
}

extension TideIntentTests {
    // Siri runs real actions. Enable only on a dedicated test device with fictional data.
    @available(iOS 27.3, *)
    @Test(.enabled(if: ProcessInfo.processInfo.environment["TIDE_RUN_SIRI_EVALUATIONS"] == "1"),
          .evaluates(TideSiriEvaluation()))
    func siriCallsExpectedActions() {
        let result = EvaluationContext.current.result
        #expect(!result.errors.hasFailures)
        #expect(result.aggregateValue(.mean(of: .intentsAllPass)) == 1)
    }
}
#endif
