import SwiftUI
import TideShared

struct CheckInHistoryMonthNavigation: View {
    @Environment(\.locale) private var locale

    let month: CheckInHistoryMonth
    let selectMonth: (TideDay?) -> Void
    let chooseMonth: () -> Void

    @ScaledMetric(relativeTo: .subheadline) private var controlSize: CGFloat = 32

    var body: some View {
        let canChangeMonth = month.previousMonth != nil || month.nextMonth != nil
        HStack(spacing: 0) {
            if canChangeMonth {
                arrow("Previous month", symbol: "chevron.backward", destination: month.previousMonth)
            }
            monthButton
            if canChangeMonth {
                arrow("Next month", symbol: "chevron.forward", destination: month.nextMonth)
            }
        }
    }

    private var monthButton: some View {
        let day = month.displayedMonth
        let actionLabel = Text(month.isCurrentMonth ? "Choose month" : "Return to current month")
        return Button(action: changeMonth) {
            Text(day.formatted(.dateTime.month(.abbreviated).year().locale(locale)))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(TidePalette.accent)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, TideSpacing.sm)
                .padding(.vertical, TideSpacing.xs)
                .frame(minHeight: controlSize)
                .background {
                    if !month.isCurrentMonth { controlBackground(Capsule()) }
                }
                .frame(minWidth: TideSpacing.touchTarget, minHeight: TideSpacing.touchTarget)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(day.formatted(.dateTime.month(.wide).year().locale(locale)))
        .accessibilityHint(actionLabel)
        .accessibilityInputLabels([actionLabel])
        .accessibilityIdentifier("history-month")
    }

    private func changeMonth() {
        if month.isCurrentMonth {
            chooseMonth()
        } else {
            selectMonth(nil)
        }
    }

    private func arrow(_ label: LocalizedStringKey, symbol: String, destination: TideDay?) -> some View {
        Button {
            guard let destination else { return }
            selectMonth(month.anchor(for: destination))
        } label: {
            Label(label, systemImage: symbol)
                .labelStyle(.iconOnly)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(TidePalette.accent)
                .frame(width: controlSize, height: controlSize)
                .background { controlBackground(Circle()) }
                .frame(minWidth: TideSpacing.touchTarget, minHeight: TideSpacing.touchTarget)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(destination == nil)
        .opacity(destination == nil ? 0.4 : 1)
    }

    private func controlBackground(_ shape: some InsettableShape) -> some View {
        shape.fill(TidePalette.accent.opacity(0.12))
            .overlay { shape.strokeBorder(TidePalette.accent.opacity(0.18), lineWidth: 1) }
    }
}
