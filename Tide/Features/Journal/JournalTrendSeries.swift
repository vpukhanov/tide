import TideShared

struct JournalTrendSeries {
    struct Point: Identifiable {
        let entry: CheckIn
        let segment: Int
        var id: TideDay { entry.day }
    }

    let points: [Point]

    init(entries: [CheckIn], days: ClosedRange<TideDay>) {
        var points: [Point] = []
        var segment = 0
        var previous: TideDay?
        for entry in entries where days.contains(entry.day) {
            if let previous, previous.distance(to: entry.day) > 1 { segment += 1 }
            previous = entry.day
            points.append(Point(entry: entry, segment: segment))
        }
        self.points = points
    }
}
