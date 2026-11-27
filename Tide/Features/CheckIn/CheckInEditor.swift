import SwiftUI
import TideShared

struct CheckInEditor: View {
    @Environment(\.dismiss) private var dismiss

    let day: TideDay
    let entry: CheckIn?
    let health: HealthAccess
    let save: (CheckInDraft) throws -> Void

    @State private var draft: CheckInDraft
    @State private var saveFailed = false
    @State private var confirmingDiscard = false

    init(day: TideDay, entry: CheckIn?, health: HealthAccess, save: @escaping (CheckInDraft) throws -> Void) {
        self.day = day
        self.entry = entry
        self.health = health
        self.save = save
        _draft = State(initialValue: CheckInDraft(entry))
    }

    private var hasChanges: Bool { draft != CheckInDraft(entry) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: TideSpacing.xl) {
                VStack(alignment: .leading, spacing: TideSpacing.md) {
                    TideSectionTitle("Sleep & Rest")
                    SleepInput(day: day, health: health, isNewEntry: entry == nil, minutes: $draft.sleep)
                    TideDivider()
                    MetricInput(metric: .restedness, selection: $draft.restedness)
                }
                VStack(alignment: .leading, spacing: TideSpacing.md) {
                    TideDivider()
                    TideSectionTitle("Mood & Energy")
                    ForEach(Metric.allCases.filter { $0 != .sleep && $0 != .restedness }) { metric in
                        if metric != .mood { TideDivider() }
                        MetricInput(metric: metric, selection: Binding(
                            get: { draft[metric] }, set: { draft[metric] = $0 }
                        ))
                    }
                }
            }
            .padding(.horizontal, TideSpacing.gutter)
            .padding(.top, TideSpacing.md)
            .padding(.bottom, TideSpacing.xl)
            .frame(maxWidth: TideSpacing.formWidth)
            .frame(maxWidth: .infinity)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { saveBar }
        .background(TidePalette.paper.ignoresSafeArea())
        .navigationTitle(day.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().year()))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel", action: cancelEditing)
            }
        }
        .interactiveDismissDisabled(hasChanges)
        .confirmationDialog("Discard changes?", isPresented: $confirmingDiscard, titleVisibility: .visible) {
            Button("Discard Changes", role: .destructive) { dismiss() }
            Button("Keep Editing", role: .cancel) {}
        }
        .alert("Check-in couldn’t be saved", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Try saving again.")
        }
    }

    private var saveBar: some View {
        VStack(spacing: TideSpacing.xs) {
            Button(action: saveDraft) {
                Text("Save")
                    .foregroundStyle(draft.remaining > 0 ? TidePalette.secondary : TidePalette.onAccent)
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            .disabled(draft.remaining > 0)
            .accessibilityIdentifier("check-in-save")
            if draft.remaining > 0 {
                Text(draft.remaining == 1 ? "1 answer left" : "\(draft.remaining) answers left")
                    .font(.caption)
                    .foregroundStyle(TidePalette.secondary)
            }
        }
        .padding(.horizontal, TideSpacing.gutter)
        .padding(.vertical, TideSpacing.sm)
        .frame(maxWidth: TideSpacing.formWidth)
        .frame(maxWidth: .infinity)
        .background(TidePalette.paper)
        .overlay(alignment: .top) { TideDivider() }
    }

    private func cancelEditing() {
        if hasChanges {
            confirmingDiscard = true
        } else {
            dismiss()
        }
    }

    private func saveDraft() {
        do {
            try save(draft)
        } catch {
            saveFailed = true
        }
    }
}
