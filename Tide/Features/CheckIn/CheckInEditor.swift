import SwiftUI
import TideShared

struct CheckInEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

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
            if typeSize.isAccessibilitySize {
                saveBar
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !typeSize.isAccessibilitySize { saveBar }
        }
        .background(TidePalette.paper.ignoresSafeArea())
        .navigationTitle(day.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().year()))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
        }
        .interactiveDismissDisabled(draft.hasChanges)
        .alert(item: $failure) { failure in
            Alert(title: failure.title, message: failure.message, dismissButton: .cancel(Text("OK")))
        }
    }

    private var saveBar: some View {
        CheckInSaveBar(canSave: draft.canSave, save: saveDraft)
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

    private enum PersistenceFailure: Identifiable {
        case save, delete

        var id: Self { self }

        var title: Text {
            switch self {
            case .save: Text("Check-in couldn’t be saved")
            case .delete: Text("Check-in couldn’t be deleted")
            }
        }

        var message: Text {
            switch self {
            case .save: Text("Try saving again.")
            case .delete: Text("Try deleting the check-in again.")
            }
        }
    }
}
