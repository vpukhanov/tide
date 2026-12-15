import SwiftUI
import TideShared

struct SleepDurationPicker: View {
    @Environment(\.dismiss) private var dismiss

    let apply: (Int?) -> Void

    private let canClear: Bool
    @State private var hours: Int
    @State private var minutes: Int

    private var validHours: ClosedRange<Int> {
        let range = Metric.sleep.validValues
        return (range.lowerBound / 60)...(range.upperBound / 60)
    }

    init(initialMinutes: Int?, apply: @escaping (Int?) -> Void) {
        let duration = initialMinutes ?? 8 * 60
        canClear = initialMinutes != nil
        _hours = State(initialValue: duration / 60)
        _minutes = State(initialValue: duration % 60)
        self.apply = apply
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                HStack(spacing: 0) {
                    Picker("Hours", selection: $hours) {
                        ForEach(validHours, id: \.self) { Text("\($0) hr").tag($0) }
                    }
                    Picker("Minutes", selection: $minutes) {
                        ForEach(0..<60, id: \.self) { Text("\($0) min").tag($0) }
                    }
                    .disabled(hours == validHours.upperBound)
                }
                .pickerStyle(.wheel)
                .padding(.horizontal, TideSpacing.lg)
                .frame(maxWidth: TideSpacing.formWidth)
                .frame(maxWidth: .infinity)
                if canClear {
                    Button("Clear") {
                        apply(nil)
                        dismiss()
                    }
                    .frame(minHeight: TideSpacing.touchTarget)
                }
            }
            .defaultScrollAnchor(.center, for: .alignment)
            .scrollBounceBehavior(.basedOnSize)
            .background { TideBackdrop() }
            .navigationTitle("Sleep duration")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark", action: dismiss.callAsFunction)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark") {
                        apply(hours * 60 + minutes)
                        dismiss()
                    }
                    .accessibilityIdentifier("sleep-apply")
                }
            }
        }
        .tint(TidePalette.accent)
        .onChange(of: hours) { _, value in
            if value == validHours.upperBound { minutes = 0 }
        }
    }
}
