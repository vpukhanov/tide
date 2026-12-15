import TideShared

struct JournalTrendSeries {
    struct Point: Identifiable {
        let day: TideDay
        let value: Int
        let segment: Int
        var id: TideDay { day }
    }

    let plots: [JournalMetricPlot]
    let latestDay: TideDay?
    private let entriesByDay: [TideDay: CheckIn]

    var isEmpty: Bool { entriesByDay.isEmpty }

    /// Entries are unique by day and ordered from oldest to newest.
    init(entries: [CheckIn], days: ClosedRange<TideDay>) {
        let entries = entries.filter { days.contains($0.day) }
        latestDay = entries.last?.day
        entriesByDay = Dictionary(uniqueKeysWithValues: entries.map { ($0.day, $0) })
        plots = Metric.allCases.map { metric in
            var points: [Point] = []
            var segment = 0
            var previous: TideDay?
            for entry in entries {
                guard let value = entry[metric] else { continue }
                if let previous, previous.distance(to: entry.day) > 1 { segment += 1 }
                previous = entry.day
                points.append(Point(day: entry.day, value: value, segment: segment))
            }
            return JournalMetricPlot(metric: metric, points: points)
        }
    }

    subscript(day: TideDay) -> CheckIn? { entriesByDay[day] }
}

struct JournalMetricPlot: Identifiable {
    let metric: Metric
    let points: [JournalTrendSeries.Point]
    let ticks: [Double]
    let domain: ClosedRange<Double>

    var id: Metric { metric }

    init(metric: Metric, points: [JournalTrendSeries.Point]) {
        self.metric = metric
        self.points = points

        let range = metric.validValues
        let lower: Double
        let middle: Double
        let upper: Double
        if metric == .sleep {
            let minimumHours = Self.chartValue(range.lowerBound, metric: metric)
            let maximumHours = Self.chartValue(range.upperBound, metric: metric)
            let hours = points.map { Self.chartValue($0.value, metric: metric) }
            let minimum = hours.min() ?? minimumHours
            let maximum = hours.max() ?? maximumHours
            lower = max(minimumHours, (minimum / 2).rounded(.down) * 2 - 2)
            upper = min(maximumHours, max(lower + 4, (maximum / 2).rounded(.up) * 2 + 2))
            middle = (lower + upper) / 2
        } else {
            lower = Double(range.lowerBound)
            middle = 3
            upper = Double(range.upperBound)
        }
        ticks = [lower, middle, upper]
        domain = (lower - 0.15)...(upper + 0.15)
    }

    func chartValue(_ value: Int) -> Double { Self.chartValue(value, metric: metric) }

    private static func chartValue(_ value: Int, metric: Metric) -> Double {
        Double(value) / (metric == .sleep ? 60 : 1)
    }
}
