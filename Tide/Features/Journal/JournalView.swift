import SwiftUI
import TideShared

struct JournalView: View {
    let entries: [CheckIn]
    let today: TideDay
    let todayEntry: CheckIn?
    let insights: JournalInsights
    let checkIn: () -> Void
    let openCheckIn: (TideDay) -> Void
    let deleteCheckIn: (TideDay) throws -> Void
    let openSettings: () -> Void

    @State private var period = JournalTrendPeriod.month
    @State private var visibleMetrics = Set(Metric.allCases)
    @State private var cursor = JournalDaySelection()
    @State private var dayToDelete: TideDay?
    @State private var deletionFailed = false

    var body: some View {
        Group {
            if entries.isEmpty {
                EmptyJournalView(today: today, startCheckIn: checkIn)
            } else {
                JournalContent(entries: entries, today: today, todayEntry: todayEntry, insights: insights,
                               checkIn: checkIn, openCheckIn: openCheckIn, confirmDeletion: { dayToDelete = $0 },
                               visibleMetrics: visibleMetrics,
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
        .alert("Delete check-in?", isPresented: showsDeletionConfirmation, presenting: dayToDelete) { day in
            Button("Delete", role: .destructive) { delete(day) }
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text("This removes the check-in from Tide on all your synced devices.")
        }
        .alert("Check-in couldn’t be deleted", isPresented: $deletionFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Try deleting the check-in again.")
        }
    }

    private var showsDeletionConfirmation: Binding<Bool> {
        Binding {
            dayToDelete != nil
        } set: { isPresented in
            if !isPresented { dayToDelete = nil }
        }
    }

    private func delete(_ day: TideDay) {
        do {
            try deleteCheckIn(day)
            if cursor.selectedDay == day { cursor.select(nil) }
        } catch {
            deletionFailed = true
        }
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
