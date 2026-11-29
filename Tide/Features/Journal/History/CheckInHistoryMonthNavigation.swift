import SwiftUI
import TideShared
import UIKit

struct CheckInHistoryMonthNavigation: View {
    let month: CheckInHistoryMonth
    let selectMonth: (TideDay?) -> Void

    @State private var showsMonthPicker = false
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
        .sheet(isPresented: $showsMonthPicker) {
            CheckInHistoryMonthPicker(month: month, selectMonth: selectMonth)
                .presentationDetents([.medium, .large])
        }
    }

    private var monthButton: some View {
        let day = month.displayedMonth
        return Button {
            if month.isCurrentMonth {
                showsMonthPicker = true
            } else {
                selectMonth(nil)
            }
        } label: {
            Text(day.formatted(.dateTime.month(.abbreviated).year()))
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
        .accessibilityLabel(day.formatted(.dateTime.month(.wide).year()))
        .accessibilityHint(Text(month.isCurrentMonth ? "Choose month" : "Return to current month"))
        .accessibilityIdentifier("history-month")
    }

    private func arrow(_ label: LocalizedStringKey, symbol: String, destination: TideDay?) -> some View {
        Button {
            guard let destination else { return }
            selectMonth(month.anchor(for: destination))
        } label: {
            Image(systemName: symbol)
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
        .accessibilityLabel(label)
    }

    private func controlBackground(_ shape: some InsettableShape) -> some View {
        shape.fill(TidePalette.accent.opacity(0.12))
            .overlay { shape.strokeBorder(TidePalette.accent.opacity(0.18), lineWidth: 1) }
    }
}

private struct CheckInHistoryMonthPicker: View {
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
        NavigationStack {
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
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        selectMonth(month.anchor(for: selection))
                        dismiss()
                    }
                    .disabled(!canApply)
                }
            }
        }
        .tint(TidePalette.accent)
        .onChange(of: months) {
            if let oldest = months.last, let newest = months.first {
                selection = min(max(selection, oldest), newest)
            }
        }
    }
}

private struct HistoryMonthDatePicker: UIViewRepresentable {
    @Binding var selection: TideDay
    let range: ClosedRange<TideDay>

    func makeUIView(context: Context) -> UIDatePicker {
        let picker = UIDatePicker()
        picker.preferredDatePickerStyle = .wheels
        picker.datePickerMode = .yearAndMonth
        picker.calendar = TideDay.calendar
        picker.timeZone = TideDay.calendar.timeZone
        picker.accessibilityIdentifier = "history-month-wheel"
        picker.addTarget(context.coordinator, action: #selector(Coordinator.monthChanged(_:)), for: .valueChanged)
        return picker
    }

    func updateUIView(_ picker: UIDatePicker, context: Context) {
        context.coordinator.selection = $selection
        let calendar = TideDay.calendar
        let minimumDate = range.lowerBound.chartDate
        let maximumDate = calendar.dateInterval(of: .month, for: range.upperBound.chartDate)?.end.addingTimeInterval(-1)
        if picker.minimumDate != minimumDate { picker.minimumDate = minimumDate }
        if picker.maximumDate != maximumDate { picker.maximumDate = maximumDate }

        let date = selection.chartDate
        if !calendar.isDate(picker.date, equalTo: date, toGranularity: .month) {
            picker.setDate(date, animated: false)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(selection: $selection)
    }

    @MainActor
    final class Coordinator: NSObject {
        var selection: Binding<TideDay>

        init(selection: Binding<TideDay>) {
            self.selection = selection
        }

        @objc func monthChanged(_ picker: UIDatePicker) {
            let calendar = TideDay.calendar
            guard let month = calendar.dateInterval(of: .month, for: picker.date) else { return }
            selection.wrappedValue = TideDay(month.start, in: calendar.timeZone)
        }
    }
}
