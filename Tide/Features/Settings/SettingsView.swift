import SwiftUI
import TideShared

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    let health: any CheckInHealthAccess
    let reminder: DailyReminder

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: TideSpacing.xl) {
                ReminderSettingsSection(reminder: reminder)
                if health.isAvailable {
                    AppleHealthSettingsSection(health: health)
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
}

struct SettingsLabel: View {
    private let title: LocalizedStringKey
    private let detail: LocalizedStringKey

    init(_ title: LocalizedStringKey, detail: LocalizedStringKey) {
        self.title = title
        self.detail = detail
    }

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.xs) {
            Text(title)
                .font(.body.weight(.medium))
                .foregroundStyle(TidePalette.ink)
            Text(detail)
                .font(.subheadline)
                .foregroundStyle(TidePalette.secondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(minHeight: TideSpacing.touchTarget, alignment: .leading)
    }
}
