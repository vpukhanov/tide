import SwiftUI
import TideShared

struct CheckInHistoryMonthPicker: View {
    @Environment(\.dismiss) private var dismiss

    let month: CheckInHistoryMonth
    let selectMonth: (TideDay?) -> Void

    @State private var selection: TideDay

    init(month: CheckInHistoryMonth, selectMonth: @escaping (TideDay?) -> Void) {
        self.month = month
        self.selectMonth = selectMonth
        let initialMonth = month.monthsWithEntries.first { $0 <= month.displayedMonth }
            ?? month.monthsWithEntries.first ?? month.displayedMonth
        _selection = State(initialValue: initialMonth)
    }

    var body: some View {
        let months = month.monthsWithEntries
        let canApply = months.contains(selection)
        ScrollView {
            VStack(spacing: TideSpacing.sm) {
                if let oldest = months.last, let newest = months.first {
                    HistoryMonthDatePicker(selection: $selection, range: oldest...newest)
                        .frame(minHeight: 216)
                }
                Text("No check-ins this month.")
                    .font(.subheadline)
                    .foregroundStyle(TidePalette.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, TideSpacing.gutter)
                    .opacity(canApply ? 0 : 1)
                    .accessibilityHidden(canApply)
            }
            .padding(.vertical, TideSpacing.sm)
            .frame(maxWidth: TideSpacing.formWidth)
            .frame(maxWidth: .infinity)
        }
        .defaultScrollAnchor(.center, for: .alignment)
        .scrollBounceBehavior(.basedOnSize)
        .background(TidePalette.paper.ignoresSafeArea())
        .navigationTitle("Choose month")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel", systemImage: "xmark", action: dismiss.callAsFunction)
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Done", systemImage: "checkmark", action: applySelection)
                    .disabled(!canApply)
            }
        }
        .onChange(of: months) {
            if let oldest = months.last, let newest = months.first {
                selection = min(max(selection, oldest), newest)
            }
        }
    }

    private func applySelection() {
        selectMonth(month.anchor(for: selection))
        dismiss()
    }
}
