import SwiftUI
import TideShared

struct CheckInSaveBar: View {
    let canSave: Bool
    let save: () -> Void

    var body: some View {
        Button(action: save) {
            Text("Save check-in")
                .foregroundStyle(canSave ? TidePalette.onAccent : TidePalette.secondary)
                .font(.body.weight(.semibold))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .buttonBorderShape(.capsule)
        .tint(TidePalette.accent)
        .disabled(!canSave)
        .accessibilityIdentifier("check-in-save")
        .padding(.horizontal, TideSpacing.gutter)
        .padding(.vertical, TideSpacing.sm)
        .frame(maxWidth: TideSpacing.formWidth)
        .frame(maxWidth: .infinity)
        .background(TidePalette.paper)
        .overlay(alignment: .top) { TideDivider() }
    }
}
