import SwiftUI
import TideShared

struct CheckInEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    let day: TideDay
    let entry: CheckIn?
    let previousMedications: [Medication]?
    let health: any SleepHealthAccess
    let cancelsReminder: Bool
    let save: (CheckInDraft) throws -> Void
    let delete: () throws -> Void

    @State private var draft: CheckInDraft
    @State private var failure: PersistenceFailure?
    @State private var replacement: CheckInDraft.Replacement?

    init(day: TideDay, entry: CheckIn?, previousMedications: [Medication]?, health: any SleepHealthAccess,
         prefill: CheckInAnswers = CheckInAnswers(), cancelsReminder: Bool = false,
         save: @escaping (CheckInDraft) throws -> Void, delete: @escaping () throws -> Void) {
        self.day = day
        self.entry = entry
        self.previousMedications = previousMedications
        self.health = health
        self.cancelsReminder = cancelsReminder
        self.save = save
        self.delete = delete
        _draft = State(initialValue: CheckInDraft(entry, prefill: prefill))
    }

    private var removeMedicationAction: (() -> Void)? {
        guard entry?.medications != nil, entry?.answers.isEmpty == true, draft.answers.isEmpty else { return nil }
        return { removeMedicationOnlyCheckIn() }
    }

    var body: some View {
        ScrollView {
            if !draft.prefill.isEmpty { review }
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
                    .accessibilityIdentifier("check-in-cancel")
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save check-in", systemImage: "checkmark") { saveDraft(draft) }
                    .disabled(!draft.canSave)
                    .accessibilityIdentifier("check-in-save")
            }
        }
        .interactiveDismissDisabled(draft.hasChanges)
        .alert("Replace saved answers?", item: $replacement) { change in
            Button("Cancel", role: .cancel) {}
            Button("Replace", role: .destructive) { saveDraft(draft.confirming(change)) }
        } message: { change in
            Text(verbatim: change.metrics.map { metric in
                let old = change.saved[metric].map(metric.display) ?? "—"
                let new = draft[metric].map(metric.display) ?? "—"
                return "\(metric.title) · \(old) → \(new)"
            }.joined(separator: "\n"))
        }
        .alert(failure?.title ?? "Check-in couldn’t be saved", item: $failure) { _ in
        } message: { failure in
            Text(failure.message)
        }
    }

    private var review: some View {
        VStack(alignment: .leading, spacing: TideSpacing.sm) {
            Label("Review before saving", systemImage: "waveform")
                .font(.headline)
                .foregroundStyle(TidePalette.accent)
            ForEach(Metric.allCases) { metric in
                if draft.prefill[metric] != nil, let value = draft[metric] {
                    LabeledContent(metric.title, value: metric.display(value))
                }
            }
            if cancelsReminder {
                Text("Saving this check-in cancels today’s reminder.")
                    .foregroundStyle(TidePalette.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .font(.subheadline)
        .padding(TideSpacing.md)
        .background(TidePalette.inset, in: .rect(cornerRadius: 16))
        .padding(.horizontal, TideSpacing.lg)
        .padding(.top, TideSpacing.md)
        .frame(maxWidth: TideSpacing.formWidth)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("check-in-prefill")
    }

    private func saveDraft(_ proposed: CheckInDraft) {
        do {
            try save(proposed)
        } catch let change as CheckInDraft.Replacement {
            replacement = change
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
