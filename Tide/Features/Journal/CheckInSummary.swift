import TideShared

extension CheckIn {
    var journalSummary: [(metric: Metric, value: Int)] {
        let metrics: [Metric] = [.mood, .sleep, .energy, .irritability, .restedness]
        return Array(metrics.compactMap { metric in
            self[metric].map { (metric: metric, value: $0) }
        }.prefix(2))
    }
}
