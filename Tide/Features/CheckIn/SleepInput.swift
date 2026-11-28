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
                SleepDurationPicker(initialMinutes: minutes) { minutes = $0 }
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
        }
        .task {
            await sleepImport.importIfNeeded(automaticallyImport: automaticallyImportSleep, newEntrySleep: newEntrySleep)
        }
    }
}
