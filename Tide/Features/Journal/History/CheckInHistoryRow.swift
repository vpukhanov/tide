import SwiftUI
import TideShared

struct CheckInHistoryRow: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .subheadline) private var dateWidth: CGFloat = 40
    @ScaledMetric(relativeTo: .subheadline) private var markSize: CGFloat = 30

    let row: CheckInHistoryMonth.Row
    let medicationEvent: MedicationChange?
    let isSelected: Bool
    let open: () -> Void
    let confirmDeletion: () -> Void

    var body: some View {
        Button(action: open) {
            HStack(spacing: TideSpacing.sm) {
                if typeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: TideSpacing.sm) {
                        Text(row.day.formatted(.dateTime.weekday(.wide).day().locale(locale)))
                            .font(.headline)
                        summary
                    }
                    .padding(.leading, TideSpacing.sm)
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    dateColumn
                    summary.frame(maxWidth: .infinity, alignment: .leading)
                }
                if row.entry != nil {
                    Image(systemName: row.isReadOnly ? "lock" : "chevron.forward")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(TidePalette.secondary)
                }
            }
            .foregroundStyle(TidePalette.ink)
            .padding(.vertical, TideSpacing.sm)
            .frame(maxWidth: .infinity, minHeight: TideSpacing.touchTarget, alignment: .leading)
            .overlay(alignment: .leading) {
                if isSelected {
                    Capsule().fill(TidePalette.accent).frame(width: 3)
                        .padding(.vertical, TideSpacing.sm)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(row.day.formatted(.dateTime.weekday(.wide).month(.wide).day().year().locale(locale)))
        .accessibilityValue(accessibilitySummary)
        .accessibilityHint(actionHint)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .swipeActions(edge: .leading) {
            if row.entry != nil, !row.isReadOnly {
                Button("Edit", systemImage: "pencil", action: open)
                    .tint(TidePalette.accent)
            }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            if let deleteTitle {
                // Defer the destructive action to the confirmation alert so cancellation keeps the row in place.
                Button("Delete", systemImage: "trash", action: confirmDeletion)
                    .tint(.red)
                    .accessibilityLabel(Text(deleteTitle))
            }
        }
        .contextMenu {
            if let deleteTitle {
                if !row.isReadOnly {
                    Button("Edit", systemImage: "pencil", action: open)
                }
                Button(deleteTitle, systemImage: "trash", role: .destructive, action: confirmDeletion)
            }
        }
    }

    private var dateColumn: some View {
        VStack(spacing: 0) {
            Text(row.day.formatted(.dateTime.day().locale(locale)))
                .font(.headline.monospacedDigit())
                .foregroundStyle(isSelected ? TidePalette.accent : TidePalette.ink)
            Text(row.day.formatted(.dateTime.weekday(.abbreviated).locale(locale)))
                .font(.caption)
                .foregroundStyle(TidePalette.secondary)
        }
        .padding(.horizontal, TideSpacing.xs)
        .frame(minWidth: dateWidth)
        .fixedSize()
    }

    @ViewBuilder
    private var summary: some View {
        if let entry = row.entry {
            let items = entry.journalSummary
            ViewThatFits(in: .horizontal) {
                HStack(spacing: TideSpacing.sm) {
                    if let first = items.first {
                        measurement(first, primary: true).fixedSize()
                        Spacer(minLength: 0)
                    }
                    trailingValue(items).fixedSize()
                }
                VStack(alignment: .leading, spacing: TideSpacing.xs) {
                    if let first = items.first {
                        measurement(first, primary: true)
                    }
                    trailingValue(items, stacked: true)
                }
            }
            .font(.subheadline)
        } else {
            HStack(spacing: TideSpacing.sm) {
                Image(systemName: "plus.circle").frame(width: markSize)
                Text("Add check-in")
            }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(TidePalette.accent)
        }
    }

    @ViewBuilder
    private func trailingValue(_ items: [JournalMeasurement], stacked: Bool = false) -> some View {
        if items.count == 2, let second = items.last {
            measurement(second, primary: false, stacked: stacked)
        } else if let medicationLabel {
            HStack(spacing: TideSpacing.sm) {
                Image(systemName: "pill")
                    .foregroundStyle(TidePalette.accent)
                    .frame(width: items.isEmpty || stacked ? markSize : nil)
                Text(medicationLabel)
                    .foregroundStyle(items.isEmpty ? TidePalette.ink : TidePalette.secondary)
            }
        }
    }

    private func measurement(_ item: JournalMeasurement, primary: Bool, stacked: Bool = false) -> some View {
        HStack(spacing: primary || stacked ? TideSpacing.sm : TideSpacing.xs) {
            if item.metric == .mood {
                MoodBloom(level: item.value)
                    .frame(width: markSize, height: markSize)
            } else {
                Image(systemName: item.metric.symbolName)
                    .foregroundStyle(item.metric.color)
                    .frame(width: primary || stacked ? markSize : nil)
            }
            Text(item.formattedValue)
                .fontWeight(primary ? .medium : .regular)
                .foregroundStyle(primary ? TidePalette.ink : TidePalette.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var deleteTitle: LocalizedStringResource? {
        guard let entry = row.entry else { return nil }
        return entry.answers.isEmpty && entry.medications != nil ? "Delete medication entry" : "Delete check-in"
    }

    private var medicationLabel: LocalizedStringResource? {
        guard let entry = row.entry, entry.journalSummary.count < 2 else { return nil }
        if let medicationEvent { return medicationEvent.isBaseline ? "Medication list" : "Medication changes" }
        if entry.answers.isEmpty, entry.medications != nil { return "Medication list" }
        return nil
    }

    private var actionHint: LocalizedStringKey {
        if row.isReadOnly { return "Opens this check-in for viewing." }
        return row.entry == nil ? "Creates a check-in for this day." : "Opens this check-in."
    }

    private var accessibilitySummary: Text {
        guard let entry = row.entry else { return Text("Add check-in") }
        var values = entry.journalSummary.map { measurement in
            String(localized: "\(measurement.metric.title): \(measurement.formattedValue)", locale: locale)
        }
        if var medicationLabel {
            medicationLabel.locale = locale
            values.append(String(localized: medicationLabel))
        }
        return Text(verbatim: values.formatted(.list(type: .and).locale(locale)))
    }
}
