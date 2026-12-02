import SwiftUI
import TideShared

struct CheckInEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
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
            if typeSize.isAccessibilitySize {
                saveBar
            }
        }
        .safeAreaBar(edge: .bottom, spacing: 0) {
            if !typeSize.isAccessibilitySize { saveBar }
        }
        .background(TidePalette.paper.ignoresSafeArea())
        .navigationTitle(day.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().year().locale(locale)))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel", systemImage: "xmark", action: dismiss.callAsFunction)
            }
        }
        .interactiveDismissDisabled(draft.hasChanges)
        .alert(failure?.title ?? "Check-in couldn’t be saved", item: $failure) { _ in
        } message: { failure in
            Text(failure.message)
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
