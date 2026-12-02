import SwiftUI
import TideShared

struct MetricInput: View {
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @Environment(\.dynamicTypeSize) private var typeSize
    let metric: Metric
    @Binding var selection: Int?

    var body: some View {
        let levels = metric.levels
        Group {
            if typeSize.isAccessibilitySize {
                levelList(levels)
            } else {
                let scaleWidth = TideSpacing.touchTarget * CGFloat(levels.count) + TideSpacing.xs * 2
                ViewThatFits(in: .horizontal) {
                    scale(levels)
                        .frame(minWidth: scaleWidth, idealWidth: scaleWidth)
                    levelList(levels)
                }
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func levelList(_ levels: [String]) -> some View {
        VStack(alignment: .leading, spacing: TideSpacing.sm) {
            MetricQuestionHeader(metric: metric)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(levels.indices, id: \.self) { index in
                    option(index, label: levels[index], showsLevelName: true)
                }
            }
        }
    }

    private func scale(_ levels: [String]) -> some View {
        VStack(alignment: .leading, spacing: TideSpacing.sm) {
            questionAndAnswer(levels)
            HStack(spacing: 0) {
                ForEach(levels.indices, id: \.self) { index in
                    option(index, label: levels[index], showsLevelName: false)
                }
            }
            .padding(TideSpacing.xs)
            .background(TidePalette.inset, in: .rect(cornerRadius: TideSpacing.md))

            HStack(alignment: .top, spacing: TideSpacing.sm) {
                Text(levels.first ?? "")
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(levels.last ?? "")
                    .multilineTextAlignment(.trailing)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .font(.caption)
            .foregroundStyle(TidePalette.secondary)
            .accessibilityHidden(true)
        }
    }

    private func questionAndAnswer(_ levels: [String]) -> some View {
        let question = MetricQuestionHeader(metric: metric)
        // Size the answer from every localized option so changing a rating keeps the layout steady.
        let answer = ZStack(alignment: .leading) {
            ForEach(levels.indices, id: \.self) { index in
                Text(levels[index])
                    .opacity(selection == index + 1 ? 1 : 0)
            }
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(TidePalette.accent)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityHidden(true)

        return ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: TideSpacing.md) {
                question
                answer
            }
            .fixedSize(horizontal: true, vertical: false)

            VStack(alignment: .leading, spacing: TideSpacing.xs) {
                question
                answer
            }
        }
    }

    private func option(_ index: Int, label: String, showsLevelName: Bool) -> some View {
        let value = index + 1
        let selected = selection == value
        return Button {
            selection = selected ? nil : value
        } label: {
            if showsLevelName {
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
                Text(value, format: .number)
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .frame(maxWidth: .infinity, minHeight: TideSpacing.touchTarget)
                    .foregroundStyle(selected ? TidePalette.onAccent : TidePalette.ink)
                    .background(selected ? TidePalette.accent : .clear, in: .rect(cornerRadius: TideSpacing.sm))
                    .overlay {
                        if selected, differentiateWithoutColor {
                            RoundedRectangle(cornerRadius: TideSpacing.xs)
                                .strokeBorder(TidePalette.onAccent, lineWidth: 2)
                                .padding(TideSpacing.xs)
                                .allowsHitTesting(false)
                        }
                    }
                    .contentShape(.rect)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(metric.title), \(label)")
        .accessibilityHint(selected ? Text("Clears this answer.") : Text(""))
        .accessibilityAddTraits(selected ? [.isSelected] : [])
        .accessibilityIdentifier("metric-\(metric.rawValue)-\(value)")
    }
}
