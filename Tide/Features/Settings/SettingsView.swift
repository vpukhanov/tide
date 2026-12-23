import SwiftUI
import TideShared

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let health: any CheckInHealthAccess
    let reminder: DailyReminder
    let store: CheckInStore

    @AppStorage("didShowNotesDisclaimer") private var didShowNotesDisclaimer = false
    @State private var keepNotesDisclaimerVisible = false
    @State private var exportStart: TideDay?
    @State private var exportEnd: TideDay?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: TideSpacing.lg + TideSpacing.xs) {
                if !didShowNotesDisclaimer || keepNotesDisclaimerVisible {
                    Text("Notes describe your check-ins. They are not a diagnosis.")
                        .font(.subheadline)
                        .foregroundStyle(TidePalette.secondary)
                        .onAppear {
                            keepNotesDisclaimerVisible = true
                            didShowNotesDisclaimer = true
                        }
                }
                ReminderSettingsSection(reminder: reminder)
                if health.isAvailable {
                    AppleHealthSettingsSection(health: health)
                }
                exportSection
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: reminder.isEnabled)
            .padding(.horizontal, TideSpacing.lg)
            .padding(.top, TideSpacing.md)
            .padding(.bottom, TideSpacing.xl)
            .frame(maxWidth: TideSpacing.formWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("settings")
        }
        .scrollBounceBehavior(.basedOnSize)
        .background { TideBackdrop() }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done", systemImage: "checkmark") { dismiss() }
            }
        }
    }

    private var exportSection: some View {
        SettingsSection("Export", systemImage: "doc.text.fill", tint: TidePalette.accent) {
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

        let from = DatePicker("From", selection: exportDate($exportStart, defaultDay: first, in: first...end),
                              in: first.chartDate...end.chartDate, displayedComponents: .date)
        let to = DatePicker("To", selection: exportDate($exportEnd, defaultDay: last, in: start...last),
                            in: start.chartDate...last.chartDate, displayedComponents: .date)
        ViewThatFits(in: .horizontal) {
            HStack(spacing: TideSpacing.md) {
                from.fixedSize()
                Spacer(minLength: 0)
                to.fixedSize()
            }
            .frame(minHeight: TideSpacing.touchTarget)
            VStack(spacing: TideSpacing.xs) {
                from.frame(minHeight: TideSpacing.touchTarget)
                TideDivider()
                to.frame(minHeight: TideSpacing.touchTarget)
            }
        }
        .datePickerStyle(.compact)
        .foregroundStyle(TidePalette.ink)
        TideDivider()
        ShareLink(item: csv, preview: SharePreview("Tide Journal")) {
            Label("Export Journal as CSV", systemImage: "square.and.arrow.up")
                .font(.body.weight(.medium))
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: TideSpacing.touchTarget, alignment: .leading)
                .contentShape(.rect)
        }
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

struct SettingsSection<Content: View>: View {
    private let title: LocalizedStringKey
    private let systemImage: String
    private let tint: Color
    private let content: Content

    init(_ title: LocalizedStringKey, systemImage: String, tint: Color, @ViewBuilder content: () -> Content) {
        self.title = title
        self.systemImage = systemImage
        self.tint = tint
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.sm) {
            HStack(alignment: .firstTextBaseline, spacing: TideSpacing.sm) {
                Image(systemName: systemImage)
                    .font(.headline)
                    .foregroundStyle(tint)
                    .accessibilityHidden(true)
                TideSectionTitle(title)
            }
            .padding(.bottom, TideSpacing.xs)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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
                .font(.footnote)
                .foregroundStyle(TidePalette.secondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(minHeight: TideSpacing.touchTarget, alignment: .leading)
    }
}
