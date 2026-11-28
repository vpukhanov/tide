import SwiftUI
import TideShared

struct SleepDurationPicker: View {
    @Environment(\.dismiss) private var dismiss

    let apply: (Int) -> Void

    @State private var hours: Int
    @State private var minutes: Int

    private var validHours: ClosedRange<Int> {
        let range = Metric.sleep.validValues
        return (range.lowerBound / 60)...(range.upperBound / 60)
    }

    init(initialMinutes: Int?, apply: @escaping (Int) -> Void) {
        let duration = initialMinutes ?? 8 * 60
        _hours = State(initialValue: duration / 60)
        _minutes = State(initialValue: duration % 60)
        self.apply = apply
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: TideSpacing.lg) {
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
                Button {
                    apply(hours * 60 + minutes)
                    dismiss()
                } label: {
                    Text("Use \(Metric.duration(hours * 60 + minutes))")
                        .foregroundStyle(TidePalette.onAccent)
                        .font(.body.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .buttonBorderShape(.capsule)
                .accessibilityIdentifier("sleep-apply")
            }
            .padding(TideSpacing.gutter)
            .frame(maxWidth: TideSpacing.formWidth)
            .frame(maxWidth: .infinity)
        }
        .onChange(of: hours) { _, value in
            if value == validHours.upperBound { minutes = 0 }
        }
        .background(TidePalette.paper.ignoresSafeArea())
        .navigationTitle("Sleep duration")
        .navigationBarTitleDisplayMode(.inline)
    }
}
