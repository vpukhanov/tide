import Foundation
import TideShared

extension ClosedRange<TideDay> {
    var dateRangeLabel: String {
        let start = lowerBound.formatted(lowerBound.year == upperBound.year
                                         ? .dateTime.month(.abbreviated).day()
                                         : .dateTime.month(.abbreviated).day().year())
        let end = upperBound.formatted(.dateTime.month(.abbreviated).day().year())
        return "\(start) – \(end)"
    }
}
