import SwiftUI
import TideShared

struct JournalView: View {
    let entries: [CheckIn]
    let today: TideDay
    let todayEntry: CheckIn?
    let insights: JournalInsights
    let checkIn: () -> Void
    let openCheckIn: (TideDay) -> Void
    let openSettings: () -> Void

    @State private var period = JournalTrendPeriod.month
    @State private var visibleMetrics = Set(Metric.allCases)
    @State private var cursor = JournalDaySelection()

    var body: some View {
        Group {
            if entries.isEmpty {
                EmptyJournalView(today: today, startCheckIn: checkIn)
            } else {
                JournalContent(entries: entries, today: today, todayEntry: todayEntry, insights: insights,
                               checkIn: checkIn, openCheckIn: openCheckIn, visibleMetrics: visibleMetrics,
                               cursor: cursor, period: $period)
            }
        }
        .background(TidePalette.paper.ignoresSafeArea())
        .navigationTitle("Journal")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !entries.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    metricsMenu
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Settings", systemImage: "gearshape", action: openSettings)
            }
        }
        .onChange(of: period) { cursor.select(nil) }
        .onChange(of: today) { cursor.select(nil) }
    }

    private var metricsMenu: some View {
        Menu("Metrics", systemImage: "line.3.horizontal.decrease") {
            ForEach(Metric.allCases) { metric in
                Toggle(metric.title, isOn: Binding(
                    get: { visibleMetrics.contains(metric) },
                    set: { isVisible in
                        if isVisible {
                            visibleMetrics.insert(metric)
                        } else {
                            visibleMetrics.remove(metric)
                        }
                    }
                ))
                .menuActionDismissBehavior(.disabled)
            }
        }
        .accessibilityIdentifier("trend-metrics")
    }

}
