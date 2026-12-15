import SwiftUI
import TideShared

struct CheckInForm: View {
    let day: TideDay
    let health: any SleepHealthAccess
    let isNewEntry: Bool
    let previousMedications: [Medication]?
    let removeMedicationOnlyCheckIn: (() -> Void)?
    @Binding var draft: CheckInDraft

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.md) {
            SleepInput(day: day, health: health, isNewEntry: isNewEntry, minutes: $draft.answers.sleep)
            ForEach([Metric.restedness, .mood, .energy, .irritability]) { metric in
                TideDivider()
                MetricInput(metric: metric, selection: $draft[metric])
            }
            TideDivider()
            MedicationInput(day: day, previousMedications: previousMedications,
                            medications: Binding(
                                get: { draft.medications },
                                set: { draft.setMedicationList($0, inherited: previousMedications) }
                            ),
                            removeMedicationOnlyCheckIn: removeMedicationOnlyCheckIn)
        }
        .padding(.horizontal, TideSpacing.lg)
        .padding(.top, TideSpacing.md)
        .padding(.bottom, TideSpacing.xl)
        .frame(maxWidth: TideSpacing.formWidth)
        .frame(maxWidth: .infinity)
    }
}
