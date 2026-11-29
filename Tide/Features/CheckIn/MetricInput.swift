import SwiftUI
import TideShared

struct MetricInput: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let metric: Metric
    @Binding var selection: Int?

    var body: some View {
        let levels = metric.levels
        VStack(alignment: .leading, spacing: TideSpacing.sm) {
            if typeSize.isAccessibilitySize {
                MetricQuestionHeader(metric: metric)
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(levels.indices, id: \.self) { index in
                        option(index, label: levels[index])
                    }
                }
            } else {
                questionAndAnswer(levels)
                HStack(spacing: 0) {
                    ForEach(levels.indices, id: \.self) { index in
                        option(index, label: levels[index])
                    }
                }
                .padding(TideSpacing.xs)
                .background(TidePalette.inset, in: .rect(cornerRadius: 12))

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
        .accessibilityElement(children: .contain)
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

    private func option(_ index: Int, label: String) -> some View {
        let value = index + 1
        let selected = selection == value
        return Button {
            selection = selected ? nil : value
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
        .accessibilityHint(selected ? Text("Clears this answer.") : Text(""))
        .accessibilityAddTraits(selected ? [.isSelected] : [])
        .accessibilityIdentifier("metric-\(metric.rawValue)-\(value)")
    }
}
