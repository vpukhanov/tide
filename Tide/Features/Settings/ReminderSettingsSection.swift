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
        VStack(alignment: .leading, spacing: TideSpacing.md) {
            TideSectionTitle("Reminders")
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
                .frame(minHeight: TideSpacing.touchTarget)
                .environment(\.timeZone, .gmt)
                TideDivider()
                Toggle(isOn: Binding(get: { reminder.isTimeSensitive }, set: { reminder.isTimeSensitive = $0 })) {
                    SettingsLabel("Time-Sensitive Reminders",
                                  detail: "Let your daily check-in reminder come through during Do Not Disturb or other Focus modes.")
                }
                if reminder.status == .needsPermission {
                    Text("Allow notifications for Tide in Settings to receive your reminder.")
                        .font(.subheadline)
                        .foregroundStyle(TidePalette.secondary)
                    Button("Open Notification Settings", action: openNotificationSettings)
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

    private func openNotificationSettings() {
        if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
            openURL(url)
        }
    }
}
