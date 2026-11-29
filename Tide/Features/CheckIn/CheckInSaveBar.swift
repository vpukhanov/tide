import SwiftUI
import TideShared

struct CheckInSaveBar: View {
    let answered: Int
    let total: Int
    let canSave: Bool
    let save: () -> Void

    var body: some View {
        let isComplete = answered == total
        let labelColor = isComplete ? TidePalette.onAccent : TidePalette.sea
        VStack(spacing: TideSpacing.sm) {
            Text("\(answered) of \(total) answered")
                .font(.caption)
                .foregroundStyle(TidePalette.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Button(action: save) {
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
}
