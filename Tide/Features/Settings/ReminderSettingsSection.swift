import SwiftUI
import TideShared
import UIKit

struct ReminderSettingsSection: View {
    @Environment(\.openURL) private var openURL

    let reminder: DailyReminder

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

    var body: some View {
        SettingsSection("Reminders", systemImage: "bell.fill", tint: Metric.energy.color) {
            Toggle(isOn: Binding(get: { reminder.isEnabled }, set: reminder.setEnabled)) {
                SettingsLabel("Daily Reminder", detail: "Get a reminder if you haven’t checked in that day.")
            }
            .disabled(reminder.isRequestingPermission)
            if reminder.isEnabled {
                TideDivider()
                DatePicker(selection: reminderTime, displayedComponents: .hourAndMinute) {
                    Text("Reminder Time")
                        .font(.body.weight(.medium))
                        .foregroundStyle(TidePalette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .datePickerStyle(.compact)
                .frame(minHeight: TideSpacing.touchTarget)
                .environment(\.timeZone, .gmt)
                TideDivider()
                Toggle(isOn: Binding(get: { reminder.isTimeSensitive }, set: { reminder.isTimeSensitive = $0 })) {
                    SettingsLabel("Time-Sensitive Reminders",
                                  detail: "Let your daily check-in reminder come through during Do Not Disturb or other Focus modes.")
                }
                if reminder.status == .needsPermission {
                    reminderNotice("Allow notifications for Tide in Settings to receive your reminder.",
                                   actionTitle: "Open Notification Settings", action: openNotificationSettings)
                } else if reminder.status == .failed {
                    reminderNotice("Tide couldn’t schedule your reminder.", actionTitle: "Try Again",
                                   action: reminder.requestPermission)
                        .disabled(reminder.isRequestingPermission)
                }
            }
        }
    }

    private func reminderNotice(_ message: LocalizedStringKey, actionTitle: LocalizedStringKey,
                                action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(message)
                .font(.subheadline)
                .foregroundStyle(TidePalette.secondary)
            Button(action: action) {
                Text(actionTitle)
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.leading)
                    .frame(minHeight: TideSpacing.touchTarget)
                    .contentShape(.rect)
            }
        }
    }

    private func openNotificationSettings() {
        if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
            openURL(url)
        }
    }
}
