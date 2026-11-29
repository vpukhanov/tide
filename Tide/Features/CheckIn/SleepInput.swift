import SwiftUI
import TideShared

struct SleepInput: View {
    @AppStorage(HealthPreference.importSleep) private var automaticallyImportSleep = false

    private let isNewEntry: Bool
    @Binding private var minutes: Int?
    @State private var sleepImport: SleepImport
    @State private var wasImported = false
    @State private var didEditDuration = false
    @State private var showingDurationPicker = false

    private var newEntrySleep: Binding<Int?>? {
        guard isNewEntry, !didEditDuration else { return nil }
        return Binding {
            minutes
        } set: { duration in
            guard !didEditDuration else { return }
            minutes = duration
            wasImported = duration != nil
        }
    }

    init(day: TideDay, health: any SleepHealthAccess, isNewEntry: Bool, minutes: Binding<Int?>) {
        self.isNewEntry = isNewEntry
        _minutes = minutes
        _sleepImport = State(initialValue: SleepImport(day: day, health: health))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.sm) {
            MetricQuestionHeader(metric: .sleep)
            Button {
                showingDurationPicker = true
            } label: {
                HStack(spacing: TideSpacing.md) {
                    VStack(alignment: .leading, spacing: TideSpacing.xs) {
                        Group {
                            if let minutes {
                                Text(Metric.duration(minutes))
                            } else {
                                Text("Enter Duration")
                            }
                        }
                        .font(.subheadline.weight(.semibold))

                        if wasImported {
                            Text("From Apple Health")
                                .font(.caption)
                                .foregroundStyle(TidePalette.secondary)
                        }
                    }
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.up.chevron.down")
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
        .sheet(isPresented: $showingDurationPicker) {
            SleepDurationPicker(initialMinutes: minutes) { duration in
                if duration != minutes {
                    didEditDuration = true
                    wasImported = false
                    minutes = duration
                }
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .task {
            await sleepImport.importIfNeeded(automaticallyImport: automaticallyImportSleep, newEntrySleep: newEntrySleep)
        }
    }
}
