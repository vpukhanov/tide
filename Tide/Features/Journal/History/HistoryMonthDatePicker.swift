import SwiftUI
import TideShared
import UIKit

struct HistoryMonthDatePicker: UIViewRepresentable {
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
        if picker.locale != context.environment.locale { picker.locale = context.environment.locale }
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
