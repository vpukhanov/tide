import SwiftUI
import TideShared

struct CheckInHistoryCards: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .caption) private var minimumCardWidth: CGFloat = 128

    let rows: [CheckInHistoryMonth.Row]
    let medications: MedicationTimeline
    let selection: JournalDaySelection
    let open: (TideDay) -> Void
    let confirmDeletion: (TideDay) -> Void

    var body: some View {
        let selectedDay = selection.selectedDay
        if rows.isEmpty {
            Text("No check-ins this month.")
                .font(.subheadline)
                .foregroundStyle(TidePalette.secondary)
        } else if typeSize.isAccessibilitySize {
            historyList(selectedDay: selectedDay)
        } else {
            ViewThatFits(in: .horizontal) {
                LazyVGrid(columns: historyColumns, alignment: .leading, spacing: TideSpacing.sm) {
                    ForEach(rows) { row in
                        card(row, selectedDay: selectedDay)
                    }
                }
                .frame(minWidth: 2 * minimumCardWidth + TideSpacing.sm)

                historyList(selectedDay: selectedDay)
            }
        }
    }

    private var historyColumns: [GridItem] {
        let column = GridItem(.flexible(minimum: minimumCardWidth), spacing: TideSpacing.sm, alignment: .topLeading)
        return [column, column]
    }

    private func historyList(selectedDay: TideDay?) -> some View {
        LazyVStack(spacing: TideSpacing.sm) {
            ForEach(rows) { row in
                card(row, selectedDay: selectedDay)
            }
        }
    }

    private func card(_ row: CheckInHistoryMonth.Row, selectedDay: TideDay?) -> some View {
        let deleteTitle: LocalizedStringResource? = row.entry.map { entry in
            entry.answers.isEmpty && entry.medications != nil ? "Delete medication entry" : "Delete check-in"
        }
        return CheckInHistoryCard(day: row.day, entry: row.entry, medicationEvent: medications.event(on: row.day),
                                  isSelected: row.day == selectedDay, isReadOnly: row.isReadOnly) {
            open(row.day)
        }
        .contextMenu {
            if let deleteTitle {
                Button(deleteTitle, systemImage: "trash", role: .destructive) { confirmDeletion(row.day) }
            }
        }
        .accessibilityActions {
            if let deleteTitle {
                Button(deleteTitle, role: .destructive) { confirmDeletion(row.day) }
            }
        }
    }
}
