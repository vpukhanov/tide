import SwiftUI
import TideShared

struct MedicationChangeTooltip: View {
    @Environment(\.locale) private var locale

    let event: MedicationChange

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.xs) {
            if event.isBaseline, event.changes.isEmpty {
                Text("No daily medications")
                    .foregroundStyle(TidePalette.secondary)
            }
            ForEach(Array(event.changes.enumerated()), id: \.offset) { _, difference in
                row(Self.content(for: difference, isBaseline: event.isBaseline, locale: locale))
            }
        }
        .frame(maxWidth: 260, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    static func accessibilitySummary(for event: MedicationChange, locale: Locale) -> Text {
        if event.changes.isEmpty { return Text("No daily medications") }
        let descriptions = event.changes.map { difference in
            let content = Self.content(for: difference, isBaseline: event.isBaseline, locale: locale)
            return String(localized: "\(content.accessibleName): \(content.spokenDose)", locale: locale)
        }
        return Text(verbatim: descriptions.formatted(.list(type: .and).locale(locale)))
    }

    private static func content(for difference: MedicationDifference, isBaseline: Bool, locale: Locale) -> RowContent {
        switch difference {
        case .added(let medication):
            let dose = dailyDose(medication, locale: locale)
            let spokenDose = isBaseline ? dose : String(localized: "Added, \(dose)", locale: locale)
            return RowContent(name: medication.name, dose: dose, icon: isBaseline ? nil : "plus.circle", spokenDose: spokenDose)
        case .stopped(let medication):
            let dose = dailyDose(medication, locale: locale)
            return RowContent(name: medication.name, dose: dose, icon: "minus.circle",
                              spokenDose: String(localized: "Stopped, \(dose)", locale: locale))
        case .changed(let previous, let current):
            let previousDose = dailyDose(previous, locale: locale)
            let currentDose = dailyDose(current, locale: locale)
            let previousAmount = previous.unit == current.unit ? previous.formattedAmount(locale: locale) : previousDose
            let sameName = previous.name == current.name
            let name = sameName ? current.name : "\(previous.name) → \(current.name)"
            let dose = previousDose == currentDose ? currentDose : "\(previousAmount) → \(currentDose)"
            let spokenName = sameName ? nil
                : String(localized: "Changed from \(previous.name) to \(current.name)", locale: locale)
            let spokenDose = previousDose == currentDose ? currentDose
                : String(localized: "Changed from \(previousDose) to \(currentDose)", locale: locale)
            return RowContent(name: name, dose: dose, icon: "arrow.left.arrow.right",
                              spokenDose: spokenDose, spokenName: spokenName)
        }
    }

    private static func dailyDose(_ medication: Medication, locale: Locale) -> String {
        String(localized: "\(medication.formattedDose(locale: locale))/day", locale: locale)
    }

    private func row(_ content: RowContent) -> some View {
        let title = Text(verbatim: content.name).fontWeight(.medium)
        let value = Text(verbatim: content.dose).monospacedDigit().foregroundStyle(TidePalette.secondary)
        return HStack(alignment: .firstTextBaseline, spacing: TideSpacing.sm) {
            if let icon = content.icon {
                Image(systemName: icon)
                    .foregroundStyle(TidePalette.accent)
                    .accessibilityHidden(true)
            }
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: TideSpacing.sm) {
                    title.fixedSize(horizontal: true, vertical: false)
                    value.fixedSize(horizontal: true, vertical: false)
                }
                VStack(alignment: .leading, spacing: 0) {
                    title
                    value
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: content.accessibleName))
        .accessibilityValue(Text(verbatim: content.spokenDose))
    }

    private struct RowContent {
        let name: String
        let dose: String
        let icon: String?
        let spokenDose: String
        var spokenName: String? = nil

        var accessibleName: String { spokenName ?? name }
    }
}
