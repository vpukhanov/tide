import Foundation
import TideShared

enum SleepSession {
    /// Merge overlapping records and then group sleep stages into a single sleep period.
    static func mainDuration(in intervals: [DateInterval], wakingBetween day: Range<Date>) -> Int? {
        var merged: [DateInterval] = []
        for interval in intervals.sorted(by: { $0.start < $1.start }) {
            if let previous = merged.last, interval.start <= previous.end {
                merged[merged.count - 1] = DateInterval(start: previous.start, end: max(previous.end, interval.end))
            } else {
                merged.append(interval)
            }
        }

        struct Session {
            var end: Date
            var asleep: TimeInterval
        }

        var sessions: [Session] = []
        for interval in merged {
            if let previous = sessions.last, interval.start.timeIntervalSince(previous.end) <= 90 * 60 {
                sessions[sessions.count - 1] = Session(end: interval.end, asleep: previous.asleep + interval.duration)
            } else {
                sessions.append(Session(end: interval.end, asleep: interval.duration))
            }
        }

        let main = sessions.filter { day.contains($0.end) }.max {
            ($0.asleep, $0.end) < ($1.asleep, $1.end)
        }
        return main.map { min(Metric.sleep.validValues.upperBound, max(1, Int(($0.asleep / 60).rounded()))) }
    }
}
