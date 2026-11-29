import SwiftUI
import TideShared

struct JournalView: View {
    let entries: [CheckIn]
    let today: TideDay
    let todayEntry: CheckIn?
    let insights: JournalInsights
    let checkIn: () -> Void
    let openCheckIn: (TideDay) -> Void
    let deleteCheckIn: (TideDay, CheckInStore.DeleteContents) throws -> Void
    let openSettings: () -> Void

    @State private var period = JournalTrendPeriod.month
    @State private var visibleMetrics = Set(Metric.allCases)
    @State private var cursor = JournalDaySelection()
    @State private var deletion: Deletion?
    @State private var deletionFailed = false

    private struct Deletion {
        let day: TideDay
        let contents: CheckInStore.DeleteContents
        let preservesMedication: Bool

        var title: LocalizedStringResource {
            switch contents {
            case .checkIn: "Delete check-in?"
            case .medications: "Delete medication entry?"
            }
        }

        var message: LocalizedStringResource {
            switch contents {
            case .checkIn:
                preservesMedication
                    ? "This removes the check-in answers from Tide on all your synced devices. The medication entry stays."
                    : "This removes the check-in from Tide on all your synced devices."
            case .medications:
                "This removes the medication entry from Tide on all your synced devices."
            }
        }
    }

    var body: some View {
        Group {
            if entries.isEmpty {
                EmptyJournalView(today: today, startCheckIn: checkIn)
            } else {
                JournalContent(entries: entries, today: today, todayEntry: todayEntry, insights: insights,
                               medications: MedicationTimeline(entries: entries),
                               checkIn: checkIn, openCheckIn: openCheckIn, confirmDeletion: confirmDeletion,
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
        .alert(Text(deletion?.title ?? "Delete check-in?"), isPresented: showsDeletionConfirmation,
               presenting: deletion) { request in
            Button("Delete", role: .destructive) { delete(request) }
            Button("Cancel", role: .cancel) {}
        } message: { request in
            Text(request.message)
        }
        .alert("Check-in couldn’t be deleted", isPresented: $deletionFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Try deleting the check-in again.")
        }
    }

    private var showsDeletionConfirmation: Binding<Bool> {
        Binding {
            deletion != nil
        } set: { isPresented in
            if !isPresented { deletion = nil }
        }
    }

    private func confirmDeletion(_ day: TideDay) {
        guard let entry = entries.first(where: { $0.day == day }) else { return }
        let medicationOnly = entry.answers.isEmpty && entry.medications != nil
        deletion = Deletion(day: day, contents: medicationOnly ? .medications : .checkIn,
                            preservesMedication: !medicationOnly && entry.medications != nil)
    }

    private func delete(_ request: Deletion) {
        do {
            try deleteCheckIn(request.day, request.contents)
            if cursor.selectedDay == request.day { cursor.select(nil) }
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
