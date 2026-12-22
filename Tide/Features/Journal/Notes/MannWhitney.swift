import Foundation

enum MannWhitney {
    static func twoSidedP(stretch: [Double], baseline: [Double]) -> Double {
        let n1 = stretch.count
        let n2 = baseline.count
        guard n1 > 0, n2 > 0 else { return 1 }

        var combined = stretch.map { (value: $0, group: 0) } + baseline.map { (value: $0, group: 1) }
        combined.sort { $0.value < $1.value }

        var ranks = [Double](repeating: 0, count: combined.count)
        var index = 0
        while index < combined.count {
            var end = index
            while end + 1 < combined.count, combined[end + 1].value == combined[index].value {
                end += 1
            }
            let average = Double(index + end + 2) / 2
            for rankIndex in index...end { ranks[rankIndex] = average }
            index = end + 1
        }

        let rankSum = zip(ranks, combined).reduce(0.0) { sum, pair in
            pair.1.group == 0 ? sum + pair.0 : sum
        }
        let u1 = rankSum - Double(n1 * (n1 + 1)) / 2
        let mu = Double(n1 * n2) / 2
        let n = n1 + n2
        var tieTerm = 0.0
        index = 0
        while index < n {
            var end = index
            while end + 1 < n, combined[end + 1].value == combined[index].value {
                end += 1
            }
            let tieCount = end - index + 1
            if tieCount > 1 { tieTerm += Double(tieCount * tieCount * tieCount - tieCount) }
            index = end + 1
        }
        let sigma2 = Double(n1 * n2) / 12 * (Double(n + 1) - tieTerm / Double(n * (n - 1)))
        guard sigma2 > 0 else { return 1 }
        let z = (u1 - mu) / sigma2.squareRoot()
        let p = erfc(abs(z) / 2.0.squareRoot())
        return min(1, max(0, p))
    }
}
