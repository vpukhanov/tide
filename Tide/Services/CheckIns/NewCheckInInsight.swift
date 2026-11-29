import TideShared

enum NewCheckInInsight {
    static func select(from orderedEntries: [CheckIn], through day: TideDay,
                       shownIDs: Set<String>) -> TideInsight? {
        let previousIDs = Set(InsightEngine.observations(in: orderedEntries, through: day.adding(-1)).map(\.id))
        return InsightEngine.observations(in: orderedEntries, through: day)
            .first { !shownIDs.contains($0.id) && !previousIDs.contains($0.id) }
    }
}
