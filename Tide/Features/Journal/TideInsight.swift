import Foundation
import TideShared

struct TideInsight: Identifiable {
    let id: String
    let title: LocalizedStringResource
    let summary: LocalizedStringResource
    let comparisonDays: ClosedRange<TideDay>
}
