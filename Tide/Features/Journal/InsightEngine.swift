import Foundation
import TideShared

enum InsightEngine {
    static func observations(in entries: [CheckIn], through day: TideDay) -> [TideInsight] {
        guard let latest = entries.last(where: { $0.day <= day }),
              latest.day.distance(to: day) <= 3 else { return [] }
        let recentDays = day.adding(-13)...day
        let earlierDays = day.adding(-27)...day.adding(-14)
        let recent = entries.filter { recentDays.contains($0.day) }
        let earlier = entries.filter { earlierDays.contains($0.day) }
        // Require coverage across each two-week window, especially both halves of the recent one.
        let firstHalf = recent.filter { $0.day <= day.adding(-7) }
        let secondHalf = recent.filter { $0.day > day.adding(-7) }
        guard hasCoverage(earlier), hasCoverage(recent),
              firstHalf.count >= 3, secondHalf.count >= 3 else { return [] }

        let comparisons = Metric.allCases.map { metric in
            Comparison(metric: metric, earlier: earlier, recent: recent,
                       firstHalf: firstHalf, secondHalf: secondHalf)
        }
        let comparisonsByMetric = Dictionary(uniqueKeysWithValues: comparisons.map { ($0.metric, $0) })
        func observation(_ id: String, _ title: LocalizedStringResource, _ summary: LocalizedStringResource) -> TideInsight {
            TideInsight(id: id, title: title, summary: summary,
                        comparisonDays: earlierDays.lowerBound...recentDays.upperBound)
        }

        let mood = comparisonsByMetric[.mood]!
        let energy = comparisonsByMetric[.energy]!
        let restedness = comparisonsByMetric[.restedness]!
        let sleep = comparisonsByMetric[.sleep]!
        var findings: [TideInsight] = []
        var paired: Set<Metric> = []
        if sleep.direction == .lower, energy.direction == .higher,
           coincide(sleep, energy, in: recent) {
            findings.append(observation("sleep-energy", "Shorter sleep, more energy",
                                        "Shorter sleep and higher energy often appeared on the same check-ins."))
            paired.formUnion([.sleep, .energy])
        }
        if mood.direction == .lower, energy.direction == .lower,
           coincide(mood, energy, in: recent) {
            findings.append(observation("mood-energy", "Lower mood, less energy",
                                        "Less pleasant mood and lower energy often appeared on the same check-ins."))
            paired.formUnion([.mood, .energy])
        }
        if sleep.direction == .lower, restedness.before >= 3, restedness.after >= 3,
           recent.count(where: { sleep.matches($0) && $0.restedness >= 3 }) * 3 >= recent.count * 2 {
            findings.append(observation("sleep-restedness", "Shorter sleep, still rested",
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
            findings.append(observation("\(metric.rawValue)-\(direction)", title,
                                        "The change appeared in both weeks of the recent period."))
        }

        // A wider middle half in both weeks helps distinguish variability from isolated extremes.
        if earlier.count >= 8, firstHalf.count >= 4, secondHalf.count >= 4,
           energy.spreadAfter >= energy.spreadBefore + 1.5,
           energy.recentHalves.allSatisfy({ middleSpread($0) >= energy.spreadBefore + 1 }) {
            findings.append(observation("energy-variability", "More variation in energy",
                                        "Your middle half of recorded energy levels covered a wider range in both recent weeks."))
        }
        return findings
    }

    private static func hasCoverage(_ entries: [CheckIn]) -> Bool {
        guard entries.count >= 6, let first = entries.first, let last = entries.last else { return false }
        return first.day.distance(to: last.day) >= 8
    }

    private static func coincide(_ first: Comparison, _ second: Comparison, in entries: [CheckIn]) -> Bool {
        entries.count(where: { first.matches($0) && second.matches($0) }) * 3 >= entries.count * 2
    }

    private enum Direction { case lower, higher }

    private struct Comparison {
        let metric: Metric
        let before: Double
        let after: Double
        let direction: Direction?
        let spreadBefore: Double
        let spreadAfter: Double
        let recentHalves: [[Double]]

        init(metric: Metric, earlier: [CheckIn], recent: [CheckIn],
             firstHalf: [CheckIn], secondHalf: [CheckIn]) {
            self.metric = metric
            let earlierValues = earlier.map { Double($0[metric]) }.sorted()
            let recentValues = recent.map { Double($0[metric]) }.sorted()
            let halves = [firstHalf, secondHalf].map { $0.map { Double($0[metric]) }.sorted() }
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
            guard let direction else { return false }
            let change = Double(entry[metric]) - before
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
