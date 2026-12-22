import SwiftUI
import TideShared

struct JournalNoteSection: View {
    @Environment(\.locale) private var locale

    let note: JournalNote
    let showEarlierStretch: () -> Void
    let dismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: TideSpacing.sm) {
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
            Text(JournalNoteCopy.body(for: note, locale: locale))
                .font(.subheadline)
                .foregroundStyle(TidePalette.secondary)
            if let earlier = JournalNoteCopy.earlierLine(for: note, locale: locale) {
                Button(earlier, action: showEarlierStretch)
                    .font(.subheadline)
                    .foregroundStyle(TidePalette.accent)
                    .accessibilityIdentifier("journal-note-earlier")
            }
            Button("Dismiss", action: dismiss)
                .font(.subheadline)
                .foregroundStyle(TidePalette.accent)
                .accessibilityIdentifier("journal-note-dismiss")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("journal-note")
    }
}
