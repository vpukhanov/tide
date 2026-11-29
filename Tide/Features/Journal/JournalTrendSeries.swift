import TideShared

struct JournalTrendSeries {
    struct Point: Identifiable {
        let day: TideDay
        let value: Int
        let segment: Int
        var id: TideDay { day }
    }

    let entries: [CheckIn]

    init(entries: [CheckIn], days: ClosedRange<TideDay>) {
        self.entries = entries.filter { days.contains($0.day) }
    }

    func points(for metric: Metric) -> [Point] {
        var points: [Point] = []
        var segment = 0
        var previous: TideDay?
        for entry in entries {
            guard let value = entry[metric] else { continue }
            if let previous, previous.distance(to: entry.day) > 1 { segment += 1 }
            previous = entry.day
            points.append(Point(day: entry.day, value: value, segment: segment))
        }
        return points
    }
}
