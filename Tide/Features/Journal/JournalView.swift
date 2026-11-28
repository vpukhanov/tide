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

    @State private var trends = JournalTrendSelection()
    @State private var historyMonth: TideDay?

    var body: some View {
        Group {
            if entries.isEmpty {
                EmptyJournalView(today: today, startCheckIn: checkIn)
            } else {
                JournalLayout { showCheckIns, inset in
                    JournalPrimaryPane(entries: entries, today: today, insights: insights, todaySummary: todaySummary,
                                       history: history, showCheckIns: showCheckIns, inset: inset, trends: $trends)
                } secondary: { inset in
                    JournalCheckInsPane(todaySummary: todaySummary, history: history, inset: inset)
                }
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
        .onChange(of: trends.period) { trends.selectedDate = nil }
        .onChange(of: trends.selectedDay) { _, day in
            if let day { historyMonth = day }
        }
        .onChange(of: today) { trends.selectedDate = nil }
    }

    private var metricsMenu: some View {
        Menu("Metrics", systemImage: "line.3.horizontal.decrease") {
            ForEach(Metric.allCases) { metric in
                Toggle(metric.title, isOn: Binding(
                    get: { trends.visibleMetrics.contains(metric) },
                    set: { isVisible in
                        if isVisible {
                            trends.visibleMetrics.insert(metric)
                        } else {
                            trends.visibleMetrics.remove(metric)
                        }
                    }
                ))
                .menuActionDismissBehavior(.disabled)
            }
        }
        .accessibilityIdentifier("trend-metrics")
    }

    private var todaySummary: TodaySummary {
        TodaySummary(day: today, entry: todayEntry, action: checkIn)
    }

    private var history: CheckInHistory {
        CheckInHistory(entries: entries, today: today, selectedDay: trends.selectedDay,
                       monthAnchor: $historyMonth, open: openCheckIn)
    }
}
