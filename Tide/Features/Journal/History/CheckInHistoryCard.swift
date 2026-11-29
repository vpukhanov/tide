import SwiftUI
import TideShared

struct CheckInHistoryCard: View {
    let day: TideDay
    let entry: CheckIn?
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
                    Label("Add check-in", systemImage: "plus.circle")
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
                shape.strokeBorder(isSelected ? TidePalette.accent.opacity(0.45) : TidePalette.stroke)
                    .allowsHitTesting(false)
            }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(day.formatted(.dateTime.weekday(.wide).month(.wide).day().year()))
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
            Text(day.formatted(.dateTime.day()))
                .font(.headline.monospacedDigit())
                .foregroundStyle(isSelected ? TidePalette.accent : TidePalette.ink)
            Text(day.formatted(.dateTime.weekday(.abbreviated)))
                .font(.caption)
                .foregroundStyle(TidePalette.secondary)
        }
    }

    private func measurements(for entry: CheckIn) -> some View {
        VStack(alignment: .leading, spacing: TideSpacing.xs) {
            ForEach(entry.journalSummary) { measurement in
                switch measurement.metric {
                case .mood:
                    HStack(alignment: .firstTextBaseline, spacing: TideSpacing.xs) {
                        MoodFace(mood: measurement.value)
                            .foregroundStyle(TidePalette.secondary)
                        Text(measurement.formattedValue)
                            .fontWeight(.medium)
                            .foregroundStyle(TidePalette.ink)
                    }
                case .sleep:
                    HStack(alignment: .firstTextBaseline, spacing: TideSpacing.xs) {
                        Image(systemName: "moon")
                        Text(measurement.formattedValue)
                    }
                    .foregroundStyle(TidePalette.secondary)
                default:
                    measurement.titledValue
                        .foregroundStyle(TidePalette.secondary)
                }
            }
        }
        .font(.caption)
    }

    private var accessibilitySummary: Text {
        guard let entry else { return Text("Add check-in") }
        let values = entry.journalSummary.map { measurement in
            "\(measurement.metric.title): \(measurement.formattedValue)"
        }
        return Text(values.formatted(.list(type: .and)))
    }
}

private struct MoodFace: View {
    @ScaledMetric(relativeTo: .caption) private var size: CGFloat = 13
    let mood: Int

    var body: some View {
        Group {
            if (4...5).contains(mood) {
                Image(systemName: "face.smiling")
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
