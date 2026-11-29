import SwiftUI
import TideShared

struct CheckInForm: View {
    let day: TideDay
    let health: any SleepHealthAccess
    let isNewEntry: Bool
    @Binding var draft: CheckInDraft

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.xl) {
            VStack(alignment: .leading, spacing: TideSpacing.md) {
                TideSectionTitle("Sleep & Rest")
                SleepInput(day: day, health: health, isNewEntry: isNewEntry, minutes: $draft.answers.sleep)
                TideDivider()
                MetricInput(metric: .restedness, selection: $draft.answers.restedness)
            }
            VStack(alignment: .leading, spacing: TideSpacing.md) {
                TideDivider()
                TideSectionTitle("Mood & Energy")
                ForEach([Metric.mood, .energy, .irritability]) { metric in
                    if metric != .mood { TideDivider() }
                    MetricInput(metric: metric, selection: Binding(
                        get: { draft[metric] }, set: { draft[metric] = $0 }
                    ))
                }
            }
        }
        .padding(.horizontal, TideSpacing.gutter)
        .padding(.top, TideSpacing.md)
        .padding(.bottom, TideSpacing.xl)
        .frame(maxWidth: TideSpacing.formWidth)
        .frame(maxWidth: .infinity)
    }
}
