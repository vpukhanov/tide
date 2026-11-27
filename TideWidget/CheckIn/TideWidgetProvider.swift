import Foundation
import TideShared
import WidgetKit

struct TideWidgetEntry: TimelineEntry {
    let date: Date
    let complete: Bool
}

struct TideWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> TideWidgetEntry {
        TideWidgetEntry(date: .now, complete: false)
    }

    func getSnapshot(in context: Context, completion: @escaping (TideWidgetEntry) -> Void) {
        completion(entry(at: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TideWidgetEntry>) -> Void) {
        let now = Date.now
        let nextDay = Calendar.autoupdatingCurrent.dateInterval(of: .day, for: now)?.end
            ?? now.addingTimeInterval(3600)
        completion(Timeline(entries: [entry(at: now), entry(at: nextDay)], policy: .after(nextDay)))
    }

    private func entry(at date: Date) -> TideWidgetEntry {
        TideWidgetEntry(date: date, complete: CheckInWidgetState.isComplete(on: TideDay(date)))
    }
}
