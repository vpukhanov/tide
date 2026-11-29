import SwiftUI
import TideShared

struct CheckInEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    let day: TideDay
    let entry: CheckIn?
    let health: any SleepHealthAccess
    let save: (CheckInDraft) throws -> Void

    @State private var draft: CheckInDraft
    @State private var saveFailed = false

    init(day: TideDay, entry: CheckIn?, health: any SleepHealthAccess, save: @escaping (CheckInDraft) throws -> Void) {
        self.day = day
        self.entry = entry
        self.health = health
        self.save = save
        _draft = State(initialValue: CheckInDraft(entry))
    }

    private var hasChanges: Bool { draft != CheckInDraft(entry) }

    var body: some View {
        ScrollView {
            CheckInForm(day: day, health: health, isNewEntry: entry == nil, draft: $draft)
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
        .interactiveDismissDisabled(hasChanges)
        .alert("Check-in couldn’t be saved", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Try saving again.")
        }
    }

    private var saveBar: some View {
        CheckInSaveBar(answered: draft.answeredCount, total: Metric.allCases.count,
                       canSave: draft.canSave, save: saveDraft)
    }

    private func saveDraft() {
        do {
            try save(draft)
        } catch {
            saveFailed = true
        }
    }
}
