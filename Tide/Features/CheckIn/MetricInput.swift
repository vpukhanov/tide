import SwiftUI
import TideShared

struct MetricInput: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let metric: Metric
    @Binding var selection: Int?

    var body: some View {
        let levels = metric.levels
        VStack(alignment: .leading, spacing: TideSpacing.sm) {
            MetricQuestionHeader(metric: metric)
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(levels.indices, id: \.self) { index in
                        option(index, label: levels[index])
                    }
                }
            } else {
                HStack(spacing: 0) {
                    ForEach(levels.indices, id: \.self) { index in
                        option(index, label: levels[index])
                    }
                }
                .padding(TideSpacing.xs)
                .background(TidePalette.inset, in: .rect(cornerRadius: 12))

                if let selection, levels.indices.contains(selection - 1) {
                    Text(levels[selection - 1])
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(TidePalette.accent)
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                } else {
                    HStack(alignment: .top, spacing: TideSpacing.sm) {
                        Text(levels.first ?? "")
                        Spacer(minLength: 0)
                        Text(levels.last ?? "").multilineTextAlignment(.trailing)
                    }
                    .font(.caption)
                    .foregroundStyle(TidePalette.secondary)
                    .accessibilityHidden(true)
                }
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func option(_ index: Int, label: String) -> some View {
        let value = index + 1
        let selected = selection == value
        return Button {
            selection = value
        } label: {
            if typeSize.isAccessibilitySize {
                HStack(spacing: TideSpacing.md) {
                    Text(label)
                    Spacer(minLength: 0)
                    if selected {
                        Image(systemName: "checkmark").accessibilityHidden(true)
                    }
                }
                .font(.subheadline.weight(selected ? .semibold : .regular))
                .foregroundStyle(selected ? TidePalette.accent : TidePalette.ink)
                .padding(.vertical, TideSpacing.sm)
                .frame(minHeight: TideSpacing.touchTarget)
                .contentShape(.rect)
            } else {
                Text(String(value))
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .frame(maxWidth: .infinity, minHeight: TideSpacing.touchTarget)
                    .foregroundStyle(selected ? TidePalette.onAccent : TidePalette.ink)
                    .background {
                        if selected {
                            RoundedRectangle(cornerRadius: 8).fill(TidePalette.accent)
                        }
                    }
                    .contentShape(.rect)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(metric.title), \(label)")
        .accessibilityAddTraits(selected ? [.isSelected] : [])
        .accessibilityIdentifier("metric-\(metric.rawValue)-\(value)")
    }
}
