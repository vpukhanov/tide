import SwiftUI
import TideShared

struct CheckInHistory: View {
    @ScaledMetric(relativeTo: .caption) private var minimumCardWidth: CGFloat = 128

    let entries: [CheckIn]
    let today: TideDay
    let selectedDay: TideDay?
    @Binding var monthAnchor: TideDay?
    let open: (TideDay) -> Void

    var body: some View {
        let month = CheckInHistoryMonth(entries: entries, today: today, anchor: monthAnchor)

        LazyVStack(alignment: .leading, spacing: 0) {
            historyHeader(month)
                .padding(.bottom, TideSpacing.sm)
            historyCards(month.rows)
        }
    }

    private func historyHeader(_ month: CheckInHistoryMonth) -> some View {
        let title = TideSectionTitle("Check-ins")
        let navigation = monthNavigation(month)
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: TideSpacing.sm) {
                title.fixedSize(horizontal: true, vertical: false)
                Spacer(minLength: 0)
                navigation.fixedSize(horizontal: true, vertical: false)
            }
            VStack(alignment: .leading, spacing: 0) {
                title
                navigation
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
    }

    private func monthNavigation(_ month: CheckInHistoryMonth) -> some View {
        HStack(spacing: 0) {
            monthButton("Previous month", symbol: "chevron.backward", destination: month.previousMonth, in: month)
            Text(month.displayedMonth.formatted(.dateTime.month(.abbreviated).year()))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(TidePalette.ink)
                .multilineTextAlignment(.center)
                .frame(minHeight: TideSpacing.touchTarget)
                .accessibilityLabel(month.displayedMonth.formatted(.dateTime.month(.wide).year()))
            monthButton("Next month", symbol: "chevron.forward", destination: month.nextMonth, in: month)
        }
    }

    @ViewBuilder
    private func monthButton(_ label: LocalizedStringKey, symbol: String, destination: TideDay?,
                             in month: CheckInHistoryMonth) -> some View {
        if let destination {
            Button {
                monthAnchor = month.anchor(for: destination)
            } label: {
                Image(systemName: symbol)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(TidePalette.accent)
                    .frame(width: 32, height: 32)
                    .background(TidePalette.accent.opacity(0.12), in: .circle)
                    .overlay {
                        Circle().strokeBorder(TidePalette.accent.opacity(0.18), lineWidth: 1)
                    }
                    .frame(minWidth: TideSpacing.touchTarget, minHeight: TideSpacing.touchTarget)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
        }
    }

    @ViewBuilder
    private func historyCards(_ rows: [CheckInHistoryMonth.Row]) -> some View {
        if rows.isEmpty {
            Text("No check-ins this month.")
                .font(.subheadline)
                .foregroundStyle(TidePalette.secondary)
        } else {
            ViewThatFits(in: .horizontal) {
                Grid(alignment: .topLeading, horizontalSpacing: TideSpacing.sm, verticalSpacing: TideSpacing.sm) {
                    ForEach(Array(stride(from: 0, to: rows.count, by: 2)), id: \.self) { index in
                        GridRow {
                            card(rows[index])
                            if index + 1 < rows.count {
                                card(rows[index + 1])
                            } else {
                                Color.clear
                                    .frame(maxWidth: .infinity)
                                    .gridCellUnsizedAxes(.vertical)
                                    .accessibilityHidden(true)
                            }
                        }
                    }
                }
                .frame(minWidth: 2 * minimumCardWidth + TideSpacing.sm)

                LazyVStack(spacing: TideSpacing.sm) {
                    ForEach(rows) { row in
                        card(row)
                    }
                }
            }
        }
    }

    private func card(_ row: CheckInHistoryMonth.Row) -> some View {
        CheckInHistoryCard(day: row.day, entry: row.entry, isSelected: row.day == selectedDay) {
            open(row.day)
        }
    }
}

#Preview("Check-in history") {
    let calendar = TideDay.calendar
    let date = calendar.date(from: DateComponents(year: 2026, month: 11, day: 27))!
    let today = TideDay(date, in: calendar.timeZone)
    let entries = [1, 2, 3, 4, 5].map { mood in
        CheckIn(day: today.adding(mood - 6), mood: mood, energy: 4, irritability: 2,
                restedness: 3, sleep: 405, revision: 1)
    }
    ScrollView {
        CheckInHistory(entries: entries, today: today.adding(1), selectedDay: today.adding(-1),
                       monthAnchor: .constant(nil), open: { _ in })
            .padding(.horizontal, TideSpacing.gutter)
    }
    .background(TidePalette.paper)
}
