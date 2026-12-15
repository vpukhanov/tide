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

    private var canImportSleep: Bool {
        automaticallyImportSleep && isNewEntry && !showingDurationPicker && !didEditDuration && minutes == nil
    }

    init(day: TideDay, health: any SleepHealthAccess, isNewEntry: Bool, minutes: Binding<Int?>) {
        self.isNewEntry = isNewEntry
        _minutes = minutes
        _sleepImport = State(initialValue: SleepImport(day: day, health: health))
    }

    var body: some View {
        Button {
            showingDurationPicker = true
        } label: {
            VStack(alignment: .leading, spacing: TideSpacing.xs) {
                MetricQuestionHeader(metric: .sleep) {
                    HStack(alignment: .firstTextBaseline, spacing: TideSpacing.xs) {
                        if let minutes {
                            Text(Metric.duration(minutes)).monospacedDigit()
                        } else {
                            Text("Enter Duration")
                        }
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption.weight(.semibold))
                            .accessibilityHidden(true)
                    }
                }
                if wasImported {
                    Text("From Apple Health")
                        .font(.caption)
                        .foregroundStyle(TidePalette.secondary)
                }
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, minHeight: TideSpacing.touchTarget, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("sleep-manual")
        .sheet(isPresented: $showingDurationPicker) {
            SleepDurationPicker(initialMinutes: minutes, apply: applyManualDuration)
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .task(id: canImportSleep) { await importDuration() }
    }

    private func importDuration() async {
        guard let duration = await sleepImport.importIfNeeded(whileEligible: { canImportSleep }),
              canImportSleep, !Task.isCancelled else { return }
        minutes = duration
        wasImported = true
    }

    private func applyManualDuration(_ duration: Int?) {
        didEditDuration = true
        guard duration != minutes else { return }
        minutes = duration
        wasImported = false
    }
}
