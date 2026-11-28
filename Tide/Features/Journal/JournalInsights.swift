import TideShared

struct JournalInsights {
    let observations: [TideInsight]
    let highlight: TideInsight?

    init(entries: [CheckIn], today: TideDay, highlightedID: TideInsight.ID?) {
        observations = InsightEngine.observations(in: entries, through: today)
        highlight = observations.first { $0.id == highlightedID }
    }
}
