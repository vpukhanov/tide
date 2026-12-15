import SwiftUI
import TideShared

struct AppleHealthSettingsSection: View {
    private enum Permission: Hashable {
        case sleep, mood
    }

    let health: any CheckInHealthAccess

    @AppStorage(HealthPreference.importSleep) private var importSleep = false
    @AppStorage(HealthPreference.shareMood) private var shareMood = false
    @State private var permissionRequest: Permission?
    @State private var permissionMessage: LocalizedStringResource?

    var body: some View {
        SettingsSection("Apple Health", systemImage: "heart.fill", tint: Metric.irritability.color) {
            Toggle(isOn: Binding(get: { importSleep }, set: changeSleepPreference)) {
                SettingsLabel("Import Sleep", detail: "Fill in sleep when you open a new check-in.")
            }
            TideDivider()
            Toggle(isOn: Binding(get: { shareMood }, set: changeMoodPreference)) {
                SettingsLabel("Share Daily Mood", detail: "Share your mood with Apple Health when it’s included in a check-in.")
            }
            if permissionRequest != nil {
                ProgressView("Requesting access…")
                    .font(.footnote)
                    .controlSize(.small)
            }
            if let permissionMessage {
                Text(permissionMessage)
                    .font(.subheadline)
                    .foregroundStyle(TidePalette.secondary)
            }
        }
        .disabled(permissionRequest != nil)
        .task(id: permissionRequest) { [permissionRequest] in
            if let permissionRequest { await requestAccess(permissionRequest) }
        }
    }

    private func changeSleepPreference(_ enabled: Bool) {
        guard permissionRequest == nil else { return }
        permissionMessage = nil
        if enabled {
            permissionRequest = .sleep
        } else {
            importSleep = false
        }
    }

    private func changeMoodPreference(_ enabled: Bool) {
        guard permissionRequest == nil else { return }
        permissionMessage = nil
        if enabled {
            permissionRequest = .mood
        } else {
            shareMood = false
        }
    }

    private func requestAccess(_ permission: Permission) async {
        guard !Task.isCancelled else { return }
        defer {
            if !Task.isCancelled { permissionRequest = nil }
        }
        do {
            switch permission {
            case .sleep:
                try await health.requestSleepAccess()
                try Task.checkCancellation()
                importSleep = true
            case .mood:
                try await health.requestMoodAccess()
                try Task.checkCancellation()
                shareMood = true
            }
        } catch {
            guard !Task.isCancelled, !(error is CancellationError) else { return }
            if (error as? HealthAccess.AccessError) == .moodSharingDenied {
                permissionMessage = "Mood sharing is off. You can allow Tide to share State of Mind in Apple Health."
            } else {
                permissionMessage = "Tide couldn’t request access. You can try again or review permissions in Apple Health."
            }
        }
    }
}
