import SwiftUI
import TideShared

struct SleepInput: View {
    @AppStorage(HealthPreference.importSleep) private var automaticallyImportSleep = false

    private let isNewEntry: Bool
    @Binding private var minutes: Int?
    @State private var sleepImport: SleepImport

    private var newEntrySleep: Binding<Int?>? { isNewEntry ? $minutes : nil }

    init(day: TideDay, health: any SleepHealthAccess, isNewEntry: Bool, minutes: Binding<Int?>) {
        self.isNewEntry = isNewEntry
        _minutes = minutes
        _sleepImport = State(initialValue: SleepImport(day: day, health: health))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.sm) {
            MetricQuestionHeader(metric: .sleep)
            NavigationLink {
                SleepDurationPicker(initialMinutes: minutes, apply: applyManualDuration)
            } label: {
                HStack(spacing: TideSpacing.md) {
                    Group {
                        if let minutes {
                            Text(Metric.duration(minutes))
                        } else {
                            Text("Enter Duration")
                        }
                    }
                    .font(.subheadline.weight(.semibold))
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.forward")
                        .font(.caption.weight(.semibold))
                        .accessibilityHidden(true)
                }
                .frame(minHeight: TideSpacing.touchTarget)
                .foregroundStyle(TidePalette.accent)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("sleep-manual")

            if sleepImport.canRequestSleepAccess {
                TideDivider()
                Button(action: requestSleepImport) {
                    Label("Import from Apple Health", systemImage: "heart.text.clipboard")
                        .font(.subheadline.weight(.medium))
                        .frame(minHeight: TideSpacing.touchTarget)
                        .contentShape(.rect)
                }
                .disabled(sleepImport.requestingSleepAccess)
            }
            if let feedback = sleepImport.feedback {
                importFeedback(feedback)
                    .font(.footnote)
                    .foregroundStyle(TidePalette.secondary)
            }
        }
        .task { await sleepImport.prepare(automaticallyImport: $automaticallyImportSleep, newEntrySleep: newEntrySleep) }
    }

    @ViewBuilder
    private func importFeedback(_ feedback: SleepImport.Feedback) -> some View {
        switch feedback {
        case .imported: Label("From Apple Health", systemImage: "checkmark.circle")
        case .noSleep: Text("No sleep was available for this date.")
        case .failed: Text("Sleep couldn’t be imported.")
        }
    }

    private func applyManualDuration(_ duration: Int) {
        minutes = duration
        sleepImport.clearFeedback()
    }

    private func requestSleepImport() {
        Task {
            await sleepImport.request(automaticallyImport: $automaticallyImportSleep, newEntrySleep: newEntrySleep)
        }
    }
}
