import Foundation
import TideShared

enum JournalNoteEngine {
    static let stretchLength = 7
    static let baselineLength = 56
    static let minimumBaselineAnswers = 12
    static let minimumStretchAnswers = 4
    static let significance = 0.05

    static func currentNote(in orderedEntries: [CheckIn], through day: TideDay) -> JournalNote? {
        guard hasSavedAnswers(on: day, in: orderedEntries) else { return nil }
        guard let kind = heldKind(in: orderedEntries, through: day) else { return nil }
        return makeNote(kind: kind, in: orderedEntries, through: day)
    }

    static func candidateKind(in orderedEntries: [CheckIn], through day: TideDay) -> JournalNoteKind? {
        let unusual = unusualMetrics(in: orderedEntries, through: day)
        if unusual[.sleep] == .lower, unusual[.energy] == .higher,
           landsTogether(.sleep, .energy, in: orderedEntries, through: day, matching: { entry, comparison in
               comparison[.sleep]?.matches(entry) == true && comparison[.energy]?.matches(entry) == true
           }) {
            return .shorterSleepHigherEnergy
        }
        if unusual[.sleep] == .lower,
           restednessStayedHigh(in: orderedEntries, through: day) {
            return .shorterSleepStillRested
        }
        if unusual[.sleep] == .higher, unusual[.energy] == .lower,
           landsTogether(.sleep, .energy, in: orderedEntries, through: day, matching: { entry, comparison in
               comparison[.sleep]?.matches(entry) == true && comparison[.energy]?.matches(entry) == true
           }) {
            return .longerSleepLowerEnergy
        }
        if unusual[.mood] == .lower, unusual[.energy] == .lower,
           landsTogether(.mood, .energy, in: orderedEntries, through: day, matching: { entry, comparison in
               comparison[.mood]?.matches(entry) == true && comparison[.energy]?.matches(entry) == true
           }) {
            return .lowerMoodLowerEnergy
        }
        if unusual[.irritability] == .higher {
            if unusual[.sleep] == .lower,
               landsTogether(.irritability, .sleep, in: orderedEntries, through: day, matching: { entry, comparison in
                   comparison[.irritability]?.matches(entry) == true && comparison[.sleep]?.matches(entry) == true
               }) {
                return .higherIrritabilityShorterSleep
            }
            if unusual[.sleep] == .higher,
               landsTogether(.irritability, .sleep, in: orderedEntries, through: day, matching: { entry, comparison in
                   comparison[.irritability]?.matches(entry) == true && comparison[.sleep]?.matches(entry) == true
               }) {
                return .higherIrritabilityLongerSleep
            }
            if unusual[.energy] == .lower,
               landsTogether(.irritability, .energy, in: orderedEntries, through: day, matching: { entry, comparison in
                   comparison[.irritability]?.matches(entry) == true && comparison[.energy]?.matches(entry) == true
               }) {
                return .higherIrritabilityLowerEnergy
            }
            if unusual[.energy] == .higher,
               landsTogether(.irritability, .energy, in: orderedEntries, through: day, matching: { entry, comparison in
                   comparison[.irritability]?.matches(entry) == true && comparison[.energy]?.matches(entry) == true
               }) {
                return .higherIrritabilityHigherEnergy
            }
        }

        for metric in [Metric.sleep, .energy, .mood, .irritability, .restedness] {
            guard let direction = unusual[metric] else { continue }
            return singleKind(metric, direction)
        }
        return nil
    }

    private static func heldKind(in orderedEntries: [CheckIn], through day: TideDay) -> JournalNoteKind? {
        guard let today = candidateKind(in: orderedEntries, through: day),
              let yesterday = candidateKind(in: orderedEntries, through: day.adding(-1)),
              today == yesterday else { return nil }
        return today
    }

    private static func makeNote(kind: JournalNoteKind, in orderedEntries: [CheckIn],
                                 through day: TideDay) -> JournalNote {
        let stretch = stretchDays(through: day)
        var stretchMedians: [Metric: Double] = [:]
        var usualMedians: [Metric: Double] = [:]
        for metric in kind.metrics {
            if let comparison = comparison(for: metric, in: orderedEntries, through: day) {
                stretchMedians[metric] = comparison.stretchMedian
                usualMedians[metric] = comparison.baselineMedian
            }
        }
        let earlier = earlierStretches(of: kind, in: orderedEntries, before: stretch.lowerBound)
        return JournalNote(
            kind: kind,
            stretch: answeredStretch(stretch, in: orderedEntries, metrics: kind.metrics),
            stretchMedians: stretchMedians,
            usualMedians: usualMedians,
            medicationChangeDay: medicationChangeDay(in: orderedEntries, stretch: stretch),
            earlierMatchCount: earlier.count,
            mostRecentEarlierStretch: earlier.last
        )
    }

    private static func earlierStretches(of kind: JournalNoteKind, in orderedEntries: [CheckIn],
                                         before currentStart: TideDay) -> [ClosedRange<TideDay>] {
        guard let first = orderedEntries.first?.day else { return [] }
        var matches: [ClosedRange<TideDay>] = []
        var end = currentStart.adding(-1)
        while end.adding(-(stretchLength - 1)) >= first {
            if candidateKind(in: orderedEntries, through: end) == kind {
                let stretch = stretchDays(through: end)
                matches.append(answeredStretch(stretch, in: orderedEntries, metrics: kind.metrics))
                end = stretch.lowerBound.adding(-1)
            } else {
                end = end.adding(-1)
            }
        }
        return matches.reversed()
    }

    private static func unusualMetrics(in orderedEntries: [CheckIn],
                                       through day: TideDay) -> [Metric: Direction] {
        var unusual: [Metric: Direction] = [:]
        for metric in Metric.allCases {
            if let direction = comparison(for: metric, in: orderedEntries, through: day)?.direction {
                unusual[metric] = direction
            }
        }
        return unusual
    }

    private static func comparison(for metric: Metric, in orderedEntries: [CheckIn],
                                   through day: TideDay) -> MetricComparison? {
        let stretch = stretchDays(through: day)
        let baseline = baselineDays(through: day)
        let stretchValues = values(for: metric, in: orderedEntries, days: stretch)
        let baselineValues = values(for: metric, in: orderedEntries, days: baseline)
        guard baselineValues.count >= minimumBaselineAnswers,
              stretchValues.count >= minimumStretchAnswers,
              hasRecentAnswer(for: metric, in: orderedEntries, through: day) else { return nil }

        let stretchMedian = quantile(stretchValues.sorted(), at: 0.5)
        let baselineMedian = quantile(baselineValues.sorted(), at: 0.5)
        let delta = stretchMedian - baselineMedian
        let direction: Direction? = {
            guard abs(delta) >= metric.unitChange,
                  MannWhitney.twoSidedP(stretch: stretchValues, baseline: baselineValues) < significance
            else { return nil }
            return delta > 0 ? .higher : .lower
        }()
        return MetricComparison(metric: metric, stretchMedian: stretchMedian,
                                baselineMedian: baselineMedian, direction: direction)
    }

    private static func landsTogether(_ first: Metric, _ second: Metric, in orderedEntries: [CheckIn],
                                      through day: TideDay,
                                      matching: (CheckIn, [Metric: MetricComparison]) -> Bool) -> Bool {
        let stretch = stretchDays(through: day)
        let paired = orderedEntries.filter {
            stretch.contains($0.day) && $0[first] != nil && $0[second] != nil
        }
        guard paired.count >= minimumStretchAnswers else { return false }
        var comparisons: [Metric: MetricComparison] = [:]
        if let firstComparison = comparison(for: first, in: orderedEntries, through: day) {
            comparisons[first] = firstComparison
        }
        if let secondComparison = comparison(for: second, in: orderedEntries, through: day) {
            comparisons[second] = secondComparison
        }
        let together = paired.count(where: { matching($0, comparisons) })
        return together * 2 > paired.count
    }

    private static func restednessStayedHigh(in orderedEntries: [CheckIn], through day: TideDay) -> Bool {
        let stretch = stretchDays(through: day)
        let days = orderedEntries.filter { stretch.contains($0.day) && $0.sleep != nil && $0.restedness != nil }
        guard days.count >= minimumStretchAnswers else { return false }
        return days.count(where: { ($0.restedness ?? 0) >= 3 }) * 2 > days.count
    }

    private static func medicationChangeDay(in orderedEntries: [CheckIn],
                                            stretch: ClosedRange<TideDay>) -> TideDay? {
        let window = stretch.lowerBound.adding(-7)...stretch.upperBound
        return MedicationTimeline(entries: orderedEntries).events.last {
            !$0.isBaseline && window.contains($0.day)
        }?.day
    }

    private static func hasSavedAnswers(on day: TideDay, in orderedEntries: [CheckIn]) -> Bool {
        orderedEntries.contains { $0.day == day && !$0.answers.isEmpty }
    }

    private static func hasRecentAnswer(for metric: Metric, in orderedEntries: [CheckIn],
                                        through day: TideDay) -> Bool {
        orderedEntries.contains {
            ($0.day == day || $0.day == day.adding(-1)) && $0[metric] != nil
        }
    }

    private static func values(for metric: Metric, in orderedEntries: [CheckIn],
                               days: ClosedRange<TideDay>) -> [Double] {
        orderedEntries.compactMap { entry in
            guard days.contains(entry.day), let value = entry[metric] else { return nil }
            return Double(value)
        }
    }

    static func stretchDays(through day: TideDay) -> ClosedRange<TideDay> {
        day.adding(-(stretchLength - 1))...day
    }

    static func baselineDays(through day: TideDay) -> ClosedRange<TideDay> {
        day.adding(-(baselineLength + stretchLength - 1))...day.adding(-stretchLength)
    }

    private static func answeredStretch(_ stretch: ClosedRange<TideDay>, in orderedEntries: [CheckIn],
                                        metrics: [Metric]) -> ClosedRange<TideDay> {
        let days = orderedEntries.compactMap { entry -> TideDay? in
            guard stretch.contains(entry.day), metrics.contains(where: { entry[$0] != nil }) else { return nil }
            return entry.day
        }
        guard let first = days.min(), let last = days.max() else { return stretch }
        return first...last
    }

    private static func singleKind(_ metric: Metric, _ direction: Direction) -> JournalNoteKind {
        switch (metric, direction) {
        case (.mood, .lower): .moodLower
        case (.mood, .higher): .moodHigher
        case (.energy, .lower): .energyLower
        case (.energy, .higher): .energyHigher
        case (.irritability, .lower): .irritabilityLower
        case (.irritability, .higher): .irritabilityHigher
        case (.restedness, .lower): .restednessLower
        case (.restedness, .higher): .restednessHigher
        case (.sleep, .lower): .sleepLower
        case (.sleep, .higher): .sleepHigher
        }
    }

    private static func quantile(_ sorted: [Double], at fraction: Double) -> Double {
        let position = Double(sorted.count - 1) * fraction
        let index = Int(position)
        let upper = min(index + 1, sorted.count - 1)
        return sorted[index] + (sorted[upper] - sorted[index]) * (position - Double(index))
    }

    enum Direction { case lower, higher }

    struct MetricComparison {
        let metric: Metric
        let stretchMedian: Double
        let baselineMedian: Double
        let direction: Direction?

        func matches(_ entry: CheckIn) -> Bool {
            guard let direction, let value = entry[metric] else { return false }
            let change = Double(value) - baselineMedian
            return (direction == .higher ? change : -change) >= metric.unitChange * 0.5
        }
    }
}
