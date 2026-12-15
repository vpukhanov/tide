import SwiftUI
import TideShared

struct CheckInEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    let day: TideDay
    let entry: CheckIn?
    let previousMedications: [Medication]?
    let health: any SleepHealthAccess
    let save: (CheckInDraft) throws -> Void
    let delete: () throws -> Void

    @State private var draft: CheckInDraft
    @State private var failure: PersistenceFailure?

    init(day: TideDay, entry: CheckIn?, previousMedications: [Medication]?, health: any SleepHealthAccess,
         save: @escaping (CheckInDraft) throws -> Void, delete: @escaping () throws -> Void) {
        self.day = day
        self.entry = entry
        self.previousMedications = previousMedications
        self.health = health
        self.save = save
        self.delete = delete
        _draft = State(initialValue: CheckInDraft(entry))
    }

    private var removeMedicationAction: (() -> Void)? {
        guard entry?.medications != nil, entry?.answers.isEmpty == true, draft.answers.isEmpty else { return nil }
        return { removeMedicationOnlyCheckIn() }
    }

    var body: some View {
        ScrollView {
            CheckInForm(day: day, health: health, isNewEntry: entry == nil,
                        previousMedications: previousMedications,
                        removeMedicationOnlyCheckIn: removeMedicationAction,
                        draft: $draft)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background { TideBackdrop() }
        .navigationTitle(day.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().year().locale(locale)))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel", systemImage: "xmark", action: dismiss.callAsFunction)
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save check-in", systemImage: "checkmark", action: saveDraft)
                    .disabled(!draft.canSave)
                    .accessibilityIdentifier("check-in-save")
            }
        }
        .interactiveDismissDisabled(draft.hasChanges)
        .alert(failure?.title ?? "Check-in couldn’t be saved", item: $failure) { _ in
        } message: { failure in
            Text(failure.message)
        }
    }

    private func saveDraft() {
        do {
            try save(draft)
        } catch {
            failure = .save
        }
    }

    private func removeMedicationOnlyCheckIn() {
        do {
            try delete()
            dismiss()
        } catch {
            failure = .delete
        }
    }

    private enum PersistenceFailure {
        case save, delete

        var title: LocalizedStringResource {
            switch self {
            case .save: "Check-in couldn’t be saved"
            case .delete: "Check-in couldn’t be deleted"
            }
        }

        var message: LocalizedStringResource {
            switch self {
            case .save: "Try saving again."
            case .delete: "Try deleting the check-in again."
            }
        }
    }
}

#if DEBUG
#Preview("New check-in") {
    NavigationStack {
        CheckInEditor(day: .today, entry: nil, previousMedications: nil,
                      health: SampleHealthAccess(sleepImportEnabled: false), save: { _ in }, delete: {})
    }
    .tint(TidePalette.accent)
}

#Preview("Editing a check-in") {
    let day = TideDay.today.adding(-1)
    let entry = CheckIn(day: day, mood: 4, energy: 4, irritability: 2, restedness: 3, sleep: 405, revision: 1)
    NavigationStack {
        CheckInEditor(day: day, entry: entry, previousMedications: [],
                      health: SampleHealthAccess(sleepImportEnabled: false), save: { _ in }, delete: {})
    }
    .tint(TidePalette.accent)
}
#endif
