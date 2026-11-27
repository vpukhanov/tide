import SwiftUI
import TideShared

struct SleepInput: View {
    @AppStorage(HealthPreference.importSleep) private var automaticallyImportSleep = false

    let day: TideDay
    let health: HealthAccess
    let isNewEntry: Bool
    @Binding var minutes: Int?

    @State private var importedSleep: Int?
    @State private var importingSleep = false
    @State private var sleepMessage: String?
    @State private var loadedSleep = false

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.sm) {
            MetricQuestionHeader(metric: .sleep)
            NavigationLink {
                SleepDurationPicker(initialMinutes: minutes, apply: applyManualDuration)
            } label: {
                HStack(spacing: TideSpacing.md) {
                    Text(minutes.map(Metric.duration) ?? "Enter Duration")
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

            if health.isAvailable {
                TideDivider()
                Button(action: requestSleepImport) {
                    Label(importedSleep == minutes && importedSleep != nil ? "Refresh from Apple Health" : "Import from Apple Health",
                          systemImage: "heart.text.clipboard")
                        .font(.subheadline.weight(.medium))
                        .frame(minHeight: TideSpacing.touchTarget)
                        .contentShape(.rect)
                }
                .disabled(importingSleep)
                if importingSleep {
                    ProgressView("Looking for sleep…").font(.footnote)
                } else if let sleepMessage {
                    Text(sleepMessage).font(.footnote).foregroundStyle(TidePalette.secondary)
                } else if importedSleep == minutes, importedSleep != nil {
                    Label("From Apple Health", systemImage: "checkmark.circle")
                        .font(.footnote)
                        .foregroundStyle(TidePalette.secondary)
                }
            }
        }
        .task {
            guard !loadedSleep else { return }
            loadedSleep = true
            if isNewEntry, automaticallyImportSleep, health.isAvailable {
                await importSleep(requestAccess: false)
            }
        }
    }

    private func applyManualDuration(_ duration: Int) {
        minutes = duration
        importedSleep = nil
        sleepMessage = nil
    }

    private func requestSleepImport() {
        Task { await importSleep(requestAccess: true) }
    }

    private func importSleep(requestAccess: Bool) async {
        let existing = minutes
        importingSleep = true
        sleepMessage = nil
        defer { importingSleep = false }
        do {
            if requestAccess {
                try await health.requestSleepAccess()
            }
            let duration = try await health.sleepMinutes(for: day)
            try Task.checkCancellation()
            guard minutes == existing else { return }
            if let duration {
                minutes = duration
                importedSleep = duration
            } else {
                sleepMessage = "No sleep recorded for this date."
            }
        } catch is CancellationError {
            return
        } catch {
            sleepMessage = "Sleep couldn’t be imported."
        }
    }
}
