import SwiftUI
import TideShared

struct MedicationInput: View {
    @Environment(\.locale) private var locale

    let day: TideDay
    let previousMedications: [Medication]?
    @Binding var medications: [Medication]?
    let removeMedicationOnlyCheckIn: (() -> Void)?

    @State private var showingEditor = false
    @State private var confirmingRemoval = false

    private var list: [Medication]? { medications ?? previousMedications }

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.sm) {
            TideSectionTitle("Medications")
            if let question {
                question
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(TidePalette.ink)
            }

            if let list {
                medicationList(list)
            } else {
                Text("See medication changes alongside your check-ins.")
                    .font(.footnote)
                    .foregroundStyle(TidePalette.secondary)
            }

            actions
        }
        .sheet(isPresented: $showingEditor) {
            MedicationListEditor(day: day, medications: list, locale: locale) { edited in
                if let list, Medication.sameList(list, edited) { return }
                medications = edited
            }
        }
    }

    private var actions: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                showingEditor = true
            } label: {
                actionLabel(list == nil ? "Track medications" : "Edit medication list", symbol: "pill")
            }
            .accessibilityIdentifier("medication-edit-list")

            if medications != nil {
                Button {
                    if removeMedicationOnlyCheckIn != nil {
                        confirmingRemoval = true
                    } else {
                        medications = nil
                    }
                } label: {
                    actionLabel("Clear medication change", symbol: "minus.circle")
                }
                .accessibilityIdentifier("medication-clear-answer")
                .confirmationDialog("Remove medication change for this date?", isPresented: $confirmingRemoval,
                                    titleVisibility: .visible) {
                    Button("Keep") {}
                    Button("Remove", role: .destructive) { removeMedicationOnlyCheckIn?() }
                } message: {
                    Text("This check-in only has a medication answer. Removing it deletes the check-in.")
                }
            }
        }
        .buttonStyle(.plain)
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(TidePalette.accent)
    }

    private func actionLabel(_ title: LocalizedStringKey, symbol: String) -> some View {
        Label(title, systemImage: symbol)
            .frame(minHeight: TideSpacing.touchTarget)
            .contentShape(.rect)
    }

    private var question: Text? {
        if let medications {
            guard let previousMedications else { return nil }
            return MedicationTimeline.hasSameMedications(previousMedications, medications)
                ? Text("Medication list") : Text("Medications changed")
        }
        guard previousMedications != nil else { return Text("Do you take any medications you’d like to track?") }
        if day == .today { return Text("Did your medications change today?") }
        let date = day.formatted(.dateTime.month(.wide).day().locale(locale))
        return Text("Did your medications change on \(date)?")
    }

    @ViewBuilder
    private func medicationList(_ list: [Medication]) -> some View {
        if list.isEmpty {
            Text("No daily medications")
                .font(.subheadline)
                .foregroundStyle(TidePalette.secondary)
        } else {
            ForEach(list) { medication in
                LabeledContent {
                    Text("\(medication.formattedDose(locale: locale))/day")
                        .monospacedDigit()
                } label: {
                    Text(medication.name)
                }
                .font(.subheadline)
            }
        }
    }
}
