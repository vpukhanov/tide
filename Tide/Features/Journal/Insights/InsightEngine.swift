import Foundation
import TideShared

enum InsightEngine {
    static func observations(in orderedEntries: [CheckIn], through day: TideDay) -> [TideInsight] {
        let recentDays = day.adding(-13)...day
        let earlierDays = day.adding(-27)...day.adding(-14)
        let comparisonEntries = orderedEntries.reversed()
            .drop { $0.day > day }
            .prefix { $0.day >= earlierDays.lowerBound }
            .reversed()
        let recent = comparisonEntries.filter { $0.day >= recentDays.lowerBound }
        let earlier = comparisonEntries.filter { $0.day <= earlierDays.upperBound }

        let comparisons = Metric.allCases.compactMap { metric in
            Comparison(metric: metric, earlier: earlier, recent: recent, through: day)
        }
        let comparisonsByMetric = Dictionary(uniqueKeysWithValues: comparisons.map { ($0.metric, $0) })
        func observation(_ id: String, _ metrics: [Metric], _ title: LocalizedStringResource,
                         _ summary: LocalizedStringResource) -> TideInsight {
            TideInsight(id: id, metrics: metrics, title: title, summary: summary,
                        comparisonDays: earlierDays.lowerBound...recentDays.upperBound)
        }

        let mood = comparisonsByMetric[.mood]
        let energy = comparisonsByMetric[.energy]
        let restedness = comparisonsByMetric[.restedness]
        let sleep = comparisonsByMetric[.sleep]
        var findings: [TideInsight] = []
        var paired: Set<Metric> = []
        if let sleep, let energy, sleep.direction == .lower, energy.direction == .higher,
           showsTogether(.sleep, .energy, in: recent, through: day,
                         matching: { sleep.matches($0) && energy.matches($0) }) {
            findings.append(observation("sleep-energy", [.sleep, .energy], "Shorter sleep, more energy",
                                        "Shorter sleep and higher energy often appeared on the same check-ins."))
            paired.formUnion([.sleep, .energy])
        }
        if let mood, let energy, mood.direction == .lower, energy.direction == .lower,
           showsTogether(.mood, .energy, in: recent, through: day,
                         matching: { mood.matches($0) && energy.matches($0) }) {
            findings.append(observation("mood-energy", [.mood, .energy], "Lower mood, less energy",
                                        "Less pleasant mood and lower energy often appeared on the same check-ins."))
            paired.formUnion([.mood, .energy])
        }
        if let sleep, let restedness, sleep.direction == .lower, restedness.before >= 3, restedness.after >= 3,
           showsTogether(.sleep, .restedness, in: recent, through: day,
                         matching: { entry in
                             guard let restedness = entry.restedness else { return false }
                             return sleep.matches(entry) && restedness >= 3
                         }) {
            findings.append(observation("sleep-restedness", [.sleep, .restedness], "Shorter sleep, still rested",
                                        "You often felt mostly or completely rested on days when you recorded shorter sleep."))
            paired.formUnion([.sleep, .restedness])
        }
        for comparison in comparisons where !paired.contains(comparison.metric) {
            guard let direction = comparison.direction else { continue }
            let metric = comparison.metric
            let title: LocalizedStringResource = switch (metric, direction) {
            case (.mood, .higher): "More pleasant mood"
            case (.mood, .lower): "Less pleasant mood"
            case (.energy, .higher): "Higher energy"
            case (.energy, .lower): "Lower energy"
            case (.irritability, .higher): "More irritability"
            case (.irritability, .lower): "Less irritability"
            case (.restedness, .higher): "Feeling more rested"
            case (.restedness, .lower): "Feeling less rested"
            case (.sleep, .higher): "Longer sleep"
            case (.sleep, .lower): "Shorter sleep"
            }
            findings.append(observation("\(metric.rawValue)-\(direction)", [metric], title,
                                        "The change appeared in both weeks of the recent period."))
        }

        // A wider middle half in both weeks helps distinguish variability from isolated extremes.
        if let energy, energy.earlierCount >= 8,
           energy.spreadAfter >= energy.spreadBefore + 1.5,
           energy.recentHalves.allSatisfy({ $0.count >= 4 && middleSpread($0) >= energy.spreadBefore + 1 }) {
            findings.append(observation("energy-variability", [.energy], "More variation in energy",
                                        "Your middle half of recorded energy levels covered a wider range in both recent weeks."))
        }
        return findings
    }

    private static func hasCoverage(_ entries: [CheckIn]) -> Bool {
        guard entries.count >= 6, let first = entries.first, let last = entries.last else { return false }
        return first.day.distance(to: last.day) >= 8
    }

    private static func hasRecentCoverage(_ entries: [CheckIn], through day: TideDay) -> Bool {
        guard hasCoverage(entries), let last = entries.last, last.day.distance(to: day) <= 3 else { return false }
        let weekBoundary = day.adding(-7)
        let firstHalfCount = entries.count(where: { $0.day <= weekBoundary })
        return firstHalfCount >= 3 && entries.count - firstHalfCount >= 3
    }

    private static func showsTogether(_ first: Metric, _ second: Metric, in recent: [CheckIn],
                                      through day: TideDay, matching: (CheckIn) -> Bool) -> Bool {
        let paired = recent.filter { $0[first] != nil && $0[second] != nil }
        return hasRecentCoverage(paired, through: day) && paired.count(where: matching) * 3 >= paired.count * 2
    }

    private enum Direction { case lower, higher }

    private struct Comparison {
        let metric: Metric
        let before: Double
        let after: Double
        let direction: Direction?
        let spreadBefore: Double
        let spreadAfter: Double
        let earlierCount: Int
        let recentHalves: [[Double]]

        init?(metric: Metric, earlier: [CheckIn], recent: [CheckIn], through day: TideDay) {
            let earlierAnswers = earlier.filter { $0[metric] != nil }
            let recentAnswers = recent.filter { $0[metric] != nil }
            guard InsightEngine.hasCoverage(earlierAnswers),
                  InsightEngine.hasRecentCoverage(recentAnswers, through: day) else { return nil }

            self.metric = metric
            let weekBoundary = day.adding(-7)
            let firstHalf = recentAnswers.filter { $0.day <= weekBoundary }
            let secondHalf = recentAnswers.filter { $0.day > weekBoundary }
            let earlierValues = earlierAnswers.compactMap { $0[metric].map(Double.init) }.sorted()
            let recentValues = recentAnswers.compactMap { $0[metric].map(Double.init) }.sorted()
            let halves = [firstHalf, secondHalf].map { entries in
                entries.compactMap { $0[metric].map(Double.init) }.sorted()
            }
            earlierCount = earlierValues.count
            recentHalves = halves
            let baseline = InsightEngine.quantile(earlierValues, at: 0.5)
            let recentMedian = InsightEngine.quantile(recentValues, at: 0.5)
            before = baseline
            after = recentMedian
            spreadBefore = InsightEngine.middleSpread(earlierValues)
            spreadAfter = InsightEngine.middleSpread(recentValues)

            let sign = recentMedian >= baseline ? 1.0 : -1.0
            let threshold = metric.unitChange
            let enoughChange = sign * (recentMedian - baseline) >= max(threshold, spreadBefore * 0.75)
            let consistent = halves.allSatisfy { values in
                sign * (InsightEngine.quantile(values, at: 0.5) - baseline) >= threshold
                    && values.count(where: { sign * ($0 - baseline) >= threshold * 0.5 }) * 3 >= values.count * 2
            }
            direction = enoughChange && consistent ? (sign > 0 ? .higher : .lower) : nil
        }

        func matches(_ entry: CheckIn) -> Bool {
            guard let direction, let value = entry[metric] else { return false }
            let change = Double(value) - before
            return (direction == .higher ? change : -change) >= metric.unitChange * 0.5
        }
    }

    private static func middleSpread(_ sorted: [Double]) -> Double {
        quantile(sorted, at: 0.75) - quantile(sorted, at: 0.25)
    }

    private static func quantile(_ sorted: [Double], at fraction: Double) -> Double {
        let position = Double(sorted.count - 1) * fraction
        let index = Int(position)
        return sorted[index] + (sorted[Int(position.rounded(.up))] - sorted[index]) * (position - Double(index))
    }
}
