import SwiftUI
import TideShared

struct ReadOnlyCheckInView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    let entry: CheckIn

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: TideSpacing.lg) {
                Text("This check-in is dated after today. You can edit it when that date arrives.")
                    .font(.subheadline)
                    .foregroundStyle(TidePalette.secondary)

                ForEach(entry.journalMeasurements) { measurement in
                    TideDivider()
                    LabeledContent(measurement.metric.title, value: measurement.formattedValue)
                }
                if let medications = entry.medications {
                    TideDivider()
                    TideSectionTitle("Medications")
                    if medications.isEmpty {
                        Text("No daily medications")
                            .foregroundStyle(TidePalette.secondary)
                    }
                    ForEach(medications) { medication in
                        LabeledContent(medication.name, value: medication.formattedDose(locale: locale))
                    }
                }
            }
            .padding(TideSpacing.gutter)
            .frame(maxWidth: TideSpacing.formWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(TidePalette.paper.ignoresSafeArea())
        .navigationTitle(entry.day.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().year()))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
        }
    }
}
