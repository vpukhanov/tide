import SwiftUI
import TideShared
import UIKit

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @AppStorage(HealthPreference.importSleep) private var importSleep = false
    @AppStorage(HealthPreference.shareMood) private var shareMood = false
    @State private var requesting = false
    @State private var permissionMessage: LocalizedStringResource?

    let health: HealthAccess
    let reminder: DailyReminder

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: TideSpacing.md) {
                reminderSection
                if health.isAvailable {
                    TideDivider()
                    VStack(alignment: .leading, spacing: TideSpacing.md) {
                        TideSectionTitle("Apple Health")
                        Toggle(isOn: Binding(get: { importSleep }, set: changeSleepPreference)) {
                            settingLabel("Import Sleep", detail: "Fill in sleep when you open a new check-in.")
                        }
                        TideDivider()
                        Toggle(isOn: Binding(get: { shareMood }, set: changeMoodPreference)) {
                            settingLabel("Share Daily Mood", detail: "Send your mood to Apple Health when you save.")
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
            }
            .padding(TideSpacing.gutter)
            .frame(maxWidth: TideSpacing.formWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(TidePalette.paper.ignoresSafeArea())
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
        }
    }

    private var reminderSection: some View {
        VStack(alignment: .leading, spacing: TideSpacing.md) {
            TideSectionTitle("Reminders")
            Toggle(isOn: Binding(get: { reminder.isEnabled }, set: reminder.setEnabled)) {
                settingLabel("Daily Reminder", detail: "Get a reminder if you haven’t checked in that day.")
            }
            .disabled(reminder.isRequestingPermission)
            if reminder.isEnabled {
                DatePicker("Reminder Time", selection: reminderTime, displayedComponents: .hourAndMinute)
                    .environment(\.timeZone, .gmt)
                Toggle(isOn: Binding(get: { reminder.isTimeSensitive }, set: { reminder.isTimeSensitive = $0 })) {
                    settingLabel("Time-Sensitive Reminders",
                                 detail: "Let your daily check-in reminder come through during Do Not Disturb or other Focus modes.")
                }
                if reminder.status == .needsPermission {
                    Text("Allow notifications for Tide in Settings to receive your reminder.")
                        .font(.subheadline)
                        .foregroundStyle(TidePalette.secondary)
                    Button("Open Notification Settings") {
                        if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                            openURL(url)
                        }
                    }
                } else if reminder.status == .failed {
                    Text("Tide couldn’t schedule your reminder.")
                        .font(.subheadline)
                        .foregroundStyle(TidePalette.secondary)
                    Button("Try Again", action: reminder.requestPermission)
                        .disabled(reminder.isRequestingPermission)
                }
            }
        }
    }

    // Store a wall-clock time so travel or daylight saving doesn’t shift the selection.
    private var reminderTime: Binding<Date> {
        Binding {
            Date(timeIntervalSinceReferenceDate: Double(reminder.minuteOfDay * 60))
        } set: { time in
            let parts = TideDay.calendar.dateComponents([.hour, .minute], from: time)
            if let hour = parts.hour, let minute = parts.minute {
                reminder.minuteOfDay = hour * 60 + minute
            }
        }
    }

    private func settingLabel(_ title: LocalizedStringKey, detail: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: TideSpacing.xs) {
            Text(title)
                .font(.body.weight(.medium))
                .foregroundStyle(TidePalette.ink)
            Text(detail)
                .font(.subheadline)
                .foregroundStyle(TidePalette.secondary)
        }
        .fixedSize(horizontal: false, vertical: true)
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
