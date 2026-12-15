import SwiftUI
import TideShared

struct ReadOnlyCheckInView: View {
    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .body) private var markSize: CGFloat = 26

    let entry: CheckIn

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: TideSpacing.md) {
                Text("This check-in is dated after today. You can edit it when that date arrives.")
                    .font(.subheadline)
                    .foregroundStyle(TidePalette.secondary)

                ForEach(entry.journalMeasurements) { measurement in
                    TideDivider()
                    LabeledContent {
                        Text(measurement.formattedValue)
                            .fontWeight(.medium)
                            .foregroundStyle(TidePalette.ink)
                    } label: {
                        HStack(spacing: TideSpacing.sm) {
                            if measurement.metric == .mood {
                                MoodBloom(level: measurement.value)
                                    .frame(width: markSize, height: markSize)
                                    .accessibilityHidden(true)
                            } else {
                                Image(systemName: measurement.metric.symbolName)
                                    .foregroundStyle(measurement.metric.color)
                                    .frame(width: markSize)
                                    .accessibilityHidden(true)
                            }
                            Text(measurement.metric.title)
                                .foregroundStyle(TidePalette.secondary)
                        }
                    }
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
            .padding(TideSpacing.lg)
            .frame(maxWidth: TideSpacing.formWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(TideBackdrop())
        .navigationTitle(entry.day.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().year()
            .locale(locale)))
        .navigationBarTitleDisplayMode(.inline)
    }
}
