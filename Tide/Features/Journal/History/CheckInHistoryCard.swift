import SwiftUI
import TideShared

struct CheckInHistoryCard: View {
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .caption) private var iconWidth: CGFloat = 17

    let day: TideDay
    let entry: CheckIn?
    let medicationEvent: MedicationChange?
    let isSelected: Bool
    let isReadOnly: Bool
    let open: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: TideSpacing.md)
        return Button(action: open) {
            VStack(alignment: .leading, spacing: TideSpacing.sm) {
                dateHeader
                if let entry {
                    measurements(for: entry)
                } else {
                    summaryRow(Text("Add check-in")) { Image(systemName: "plus.circle") }
                        .font(.caption.weight(.medium))
                        .foregroundStyle(TidePalette.accent)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(TideSpacing.md)
            .frame(maxWidth: .infinity, minHeight: TideSpacing.touchTarget, maxHeight: .infinity,
                   alignment: .topLeading)
            .background {
                shape.fill(entry == nil ? TidePalette.paper : TidePalette.inset)
                if isSelected {
                    shape.fill(TidePalette.accent.opacity(0.08))
                }
            }
            .overlay {
                shape.strokeBorder(isSelected ? TidePalette.accent.opacity(0.45) : TidePalette.stroke,
                                   lineWidth: isSelected && differentiateWithoutColor ? 3 : 1)
                    .allowsHitTesting(false)
            }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(day.formatted(.dateTime.weekday(.wide).month(.wide).day().year().locale(locale)))
        .accessibilityValue(accessibilitySummary)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityHint(actionHint)
    }

    private var actionHint: LocalizedStringKey {
        if isReadOnly { return "Opens this check-in for viewing." }
        return entry == nil ? "Creates a check-in for this day." : "Opens this check-in."
    }

    private var dateHeader: some View {
        HStack(alignment: .firstTextBaseline, spacing: TideSpacing.xs) {
            Text(day.formatted(.dateTime.day().locale(locale)))
                .font(.headline.monospacedDigit())
                .foregroundStyle(isSelected ? TidePalette.accent : TidePalette.ink)
            Text(day.formatted(.dateTime.weekday(.abbreviated).locale(locale)))
                .font(.caption)
                .foregroundStyle(TidePalette.secondary)
        }
    }

    private func measurements(for entry: CheckIn) -> some View {
        VStack(alignment: .leading, spacing: TideSpacing.xs) {
            ForEach(entry.journalSummary) { measurement in
                let isMood = measurement.metric == .mood
                let value = Text(measurement.formattedValue)
                    .fontWeight(isMood ? .medium : nil)
                    .foregroundStyle(isMood ? TidePalette.ink : TidePalette.secondary)
                summaryRow(value) {
                    if isMood {
                        MoodFace(mood: measurement.value)
                    } else {
                        Image(systemName: measurement.metric.symbolName)
                    }
                }
            }
            if let medicationLabel {
                summaryRow(Text(medicationLabel)) { Image(systemName: "pill") }
            }
        }
        .font(.caption)
        .foregroundStyle(TidePalette.secondary)
    }

    private func summaryRow<Icon: View>(_ value: Text, @ViewBuilder icon: () -> Icon) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: TideSpacing.xs) {
            icon()
                .frame(width: iconWidth)
                .accessibilityHidden(true)
            value
        }
    }

    private var medicationLabel: LocalizedStringResource? {
        guard let entry, entry.journalSummary.count < 2 else { return nil }
        if let medicationEvent { return medicationEvent.isBaseline ? "Medication list" : "Medication changes" }
        if entry.answers.isEmpty, entry.medications != nil { return "Medication list" }
        return nil
    }

    private var accessibilitySummary: Text {
        guard let entry else { return Text("Add check-in") }
        var values = entry.journalSummary.map { measurement in
            String(localized: "\(measurement.metric.title): \(measurement.formattedValue)", locale: locale)
        }
        if var medicationLabel {
            medicationLabel.locale = locale
            values.append(String(localized: medicationLabel))
        }
        return Text(verbatim: values.formatted(.list(type: .and).locale(locale)))
    }
}

private struct MoodFace: View {
    @ScaledMetric(relativeTo: .caption) private var size: CGFloat = 13
    let mood: Int

    var body: some View {
        Group {
            if (4...5).contains(mood) {
                Image(systemName: Metric.mood.symbolName)
            } else {
                MoodFaceOutline(isSad: (1...2).contains(mood))
                    .stroke(style: StrokeStyle(lineWidth: size / 11, lineCap: .round))
                    .frame(width: size, height: size)
                    .alignmentGuide(.firstTextBaseline) { $0.height * 0.83 }
            }
        }
        .accessibilityHidden(true)
    }
}

private struct MoodFaceOutline: Shape {
    let isSad: Bool

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addEllipse(in: CGRect(x: 0.07, y: 0.07, width: 0.86, height: 0.86))
        path.move(to: CGPoint(x: 0.34, y: 0.38))
        path.addLine(to: CGPoint(x: 0.34, y: 0.42))
        path.move(to: CGPoint(x: 0.66, y: 0.38))
        path.addLine(to: CGPoint(x: 0.66, y: 0.42))
        path.move(to: CGPoint(x: 0.34, y: 0.69))
        path.addQuadCurve(to: CGPoint(x: 0.66, y: 0.69),
                          control: CGPoint(x: 0.5, y: isSad ? 0.49 : 0.69))
        return path.applying(CGAffineTransform(scaleX: rect.width, y: rect.height))
    }
}
