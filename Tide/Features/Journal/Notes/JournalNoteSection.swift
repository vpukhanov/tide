import SwiftUI
import TideShared

struct JournalNoteSection: View {
    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .body) private var dismissSize = 32.0

    let note: JournalNote
    let showEarlierStretch: () -> Void
    let dismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.sm) {
            HStack(alignment: .center, spacing: TideSpacing.sm) {
                HStack(alignment: .firstTextBaseline, spacing: TideSpacing.xs) {
                    Image(systemName: "sparkle")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(TidePalette.accent)
                        .accessibilityHidden(true)
                    Text(JournalNoteCopy.title(for: note.kind))
                        .font(.body.weight(.semibold))
                        .foregroundStyle(TidePalette.ink)
                        .accessibilityAddTraits(.isHeader)
                }
                Spacer(minLength: TideSpacing.sm)
                dismissButton
            }
            Text(JournalNoteCopy.body(for: note, locale: locale))
                .font(.subheadline)
                .foregroundStyle(TidePalette.secondary)
            if let earlier = JournalNoteCopy.earlierLine(for: note, locale: locale) {
                Button(earlier, action: showEarlierStretch)
                    .font(.subheadline)
                    .foregroundStyle(TidePalette.accent)
                    .accessibilityIdentifier("journal-note-earlier")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("journal-note")
    }

    private var dismissButton: some View {
        Button(action: dismiss) {
            Image(systemName: "xmark")
                .font(.body.weight(.semibold))
                .foregroundStyle(TidePalette.accent)
                .frame(width: dismissSize, height: dismissSize)
                .background(TidePalette.accent.opacity(0.10), in: .circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Dismiss")
        .accessibilityIdentifier("journal-note-dismiss")
    }
}
