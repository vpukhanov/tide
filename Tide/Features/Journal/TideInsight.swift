import TideShared

struct TideInsight: Identifiable {
    let id: String
    let title: String
    let summary: String
    let comparisonDays: ClosedRange<TideDay>
}
