import SwiftUI
import TideShared

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    let health: any CheckInHealthAccess
    let reminder: DailyReminder
    let store: CheckInStore

    @State private var exportStart: TideDay?
    @State private var exportEnd: TideDay?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: TideSpacing.xl) {
                ReminderSettingsSection(reminder: reminder)
                if health.isAvailable {
                    AppleHealthSettingsSection(health: health)
                }
                exportSection
            }
            .padding(TideSpacing.gutter)
            .frame(maxWidth: TideSpacing.formWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(TidePalette.paper.ignoresSafeArea())
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
        }
    }

    private var exportSection: some View {
        VStack(alignment: .leading, spacing: TideSpacing.md) {
            TideSectionTitle("Export")
            if store.loadFailed {
                exportStatus("Tide couldn’t open your saved check-ins.")
            } else if let first = store.entries.first?.day, let last = store.entries.last?.day {
                exportControls(first: first, last: last)
            } else {
                exportStatus("No check-ins to export.")
            }
        }
        .environment(\.calendar, TideDay.calendar)
        .environment(\.timeZone, TideDay.calendar.timeZone)
    }

    @ViewBuilder
    private func exportControls(first: TideDay, last: TideDay) -> some View {
        let start = min(max(exportStart ?? first, first), last)
        let end = min(max(exportEnd ?? last, start), last)
        let csv = JournalCSV(entries: store.entries, days: start...end)

        DatePicker("From", selection: exportDate($exportStart, defaultDay: first, in: first...end),
                   in: first.chartDate...end.chartDate, displayedComponents: .date)
            .frame(minHeight: TideSpacing.touchTarget)
        TideDivider()
        DatePicker("To", selection: exportDate($exportEnd, defaultDay: last, in: start...last),
                   in: start.chartDate...last.chartDate, displayedComponents: .date)
            .frame(minHeight: TideSpacing.touchTarget)
        TideDivider()
        ShareLink("Export Journal as CSV", item: csv, preview: SharePreview("Tide Journal"))
            .frame(minHeight: TideSpacing.touchTarget)
            .disabled(csv.entries.isEmpty)
        if csv.entries.isEmpty {
            exportStatus("No check-ins in this range.")
        }
    }

    private func exportDate(_ selection: Binding<TideDay?>, defaultDay: TideDay,
                            in days: ClosedRange<TideDay>) -> Binding<Date> {
        Binding {
            min(max(selection.wrappedValue ?? defaultDay, days.lowerBound), days.upperBound).chartDate
        } set: { date in
            selection.wrappedValue = TideDay(date, in: TideDay.calendar.timeZone)
        }
    }

    private func exportStatus(_ message: LocalizedStringKey) -> some View {
        Text(message)
            .font(.subheadline)
            .foregroundStyle(TidePalette.secondary)
    }
}

struct SettingsLabel: View {
    private let title: LocalizedStringKey
    private let detail: LocalizedStringKey

    init(_ title: LocalizedStringKey, detail: LocalizedStringKey) {
        self.title = title
        self.detail = detail
    }

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.xs) {
            Text(title)
                .font(.body.weight(.medium))
                .foregroundStyle(TidePalette.ink)
            Text(detail)
                .font(.subheadline)
                .foregroundStyle(TidePalette.secondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(minHeight: TideSpacing.touchTarget, alignment: .leading)
    }
}
