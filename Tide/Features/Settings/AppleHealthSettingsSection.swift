import SwiftUI
import TideShared

struct AppleHealthSettingsSection: View {
    let health: any CheckInHealthAccess

    @AppStorage(HealthPreference.importSleep) private var importSleep = false
    @AppStorage(HealthPreference.shareMood) private var shareMood = false
    @State private var requesting = false
    @State private var permissionMessage: LocalizedStringResource?

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.md) {
            TideSectionTitle("Apple Health")
            Toggle(isOn: Binding(get: { importSleep }, set: changeSleepPreference)) {
                SettingsLabel("Import Sleep", detail: "Fill in sleep when you open a new check-in.")
            }
            TideDivider()
            Toggle(isOn: Binding(get: { shareMood }, set: changeMoodPreference)) {
                SettingsLabel("Share Daily Mood", detail: "Share your mood with Apple Health when it’s included in a check-in.")
            }
            if requesting { ProgressView("Requesting access…") }
            if let permissionMessage {
                Text(permissionMessage)
                    .font(.subheadline)
                    .foregroundStyle(TidePalette.secondary)
            }
        }
        .disabled(requesting)
    }

    private func changeSleepPreference(_ enabled: Bool) {
        if enabled {
            request {
                try await health.requestSleepAccess()
                importSleep = true
            }
        } else {
            importSleep = false
            permissionMessage = nil
        }
    }

    private func changeMoodPreference(_ enabled: Bool) {
        if enabled {
            request {
                try await health.requestMoodAccess()
                shareMood = true
            }
        } else {
            shareMood = false
            permissionMessage = nil
        }
    }

    private func request(_ action: @escaping @MainActor () async throws -> Void) {
        requesting = true
        permissionMessage = nil
        Task {
            defer { requesting = false }
            do {
                try await action()
            } catch HealthAccess.AccessError.moodSharingDenied {
                permissionMessage = "Mood sharing is off. You can allow Tide to share State of Mind in Apple Health."
            } catch {
                permissionMessage = "Tide couldn’t request access. You can try again or review permissions in Apple Health."
            }
        }
    }
}
