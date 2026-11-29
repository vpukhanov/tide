import SwiftUI
import TideShared

struct JournalMeasurement: Identifiable {
    let metric: Metric
    let value: Int

    var id: Metric { metric }
    var formattedValue: String { metric.display(value) }
    var titledValue: Text { Text("\(metric.title) · \(formattedValue)") }
}

extension CheckIn {
    var journalSummary: [JournalMeasurement] {
        Array(journalMeasurements(in: [.mood, .sleep, .energy, .irritability, .restedness]).prefix(2))
    }

    var journalMeasurements: [JournalMeasurement] { journalMeasurements(in: Metric.allCases) }

    private func journalMeasurements(in metrics: [Metric]) -> [JournalMeasurement] {
        metrics.compactMap { metric in
            self[metric].map { JournalMeasurement(metric: metric, value: $0) }
        }
    }
}
