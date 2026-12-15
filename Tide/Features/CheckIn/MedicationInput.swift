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
            editListButton
            if let list {
                medicationList(list)
            }
            if medications != nil {
                clearButton
            }
        }
        .sheet(isPresented: $showingEditor) {
            MedicationListEditor(day: day, medications: list, locale: locale) { edited in
                if let list, Medication.sameList(list, edited) { return }
                medications = edited
            }
        }
    }

    private var editListButton: some View {
        Button {
            showingEditor = true
        } label: {
            VStack(alignment: .leading, spacing: TideSpacing.xs) {
                HStack(alignment: .firstTextBaseline, spacing: TideSpacing.sm) {
                    CheckInFieldTitle(title: list == nil ? Text("Track medications") : Text("Medications"),
                                      symbol: "pill.fill", color: TidePalette.accent)
                    Spacer(minLength: 0)
                    Image(systemName: list == nil ? "plus.circle" : "pencil")
                        .foregroundStyle(TidePalette.accent)
                }
                .font(.headline)
                if let question {
                    question.font(.subheadline).foregroundStyle(TidePalette.secondary)
                }
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, minHeight: TideSpacing.touchTarget, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(list == nil ? Text("Track medications") : Text("Edit medication list"))
        .accessibilityValue(question ?? Text(""))
        .accessibilityIdentifier("medication-edit-list")
    }

    private var clearButton: some View {
        Button {
            if removeMedicationOnlyCheckIn != nil {
                confirmingRemoval = true
            } else {
                medications = nil
            }
        } label: {
            Label("Clear medication change", systemImage: "minus.circle")
                .font(.subheadline.weight(.medium))
                .frame(minHeight: TideSpacing.touchTarget)
                .contentShape(.rect)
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
