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
            questions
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

    private var questions: some View {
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

    private var saveBar: some View {
        let total = Metric.allCases.count
        let answered = draft.answeredCount
        let canSave = draft.canSave
        let isComplete = answered == total
        let labelColor = isComplete ? TidePalette.onAccent : TidePalette.sea
        return VStack(spacing: TideSpacing.sm) {
            Text("\(answered) of \(total) answered")
                .font(.caption)
                .foregroundStyle(TidePalette.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Button(action: saveDraft) {
                Text("Save check-in")
                    .foregroundStyle(canSave ? labelColor : TidePalette.secondary)
                    .font(.body.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            .tint(canSave && !isComplete ? TidePalette.warning : TidePalette.accent)
            .disabled(!canSave)
            .accessibilityIdentifier("check-in-save")
        }
        .padding(.horizontal, TideSpacing.gutter)
        .padding(.vertical, TideSpacing.sm)
        .frame(maxWidth: TideSpacing.formWidth)
        .frame(maxWidth: .infinity)
        .background(TidePalette.paper)
        .overlay(alignment: .top) { TideDivider() }
    }

    private func saveDraft() {
        do {
            try save(draft)
        } catch {
            saveFailed = true
        }
    }
}
