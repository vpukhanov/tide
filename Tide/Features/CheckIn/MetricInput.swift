import SwiftUI
import TideShared

struct MetricInput: View {
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .subheadline) private var stopSize: CGFloat = 30

    let metric: Metric
    @Binding var selection: Int?

    var body: some View {
        let levels = metric.levels
        Group {
            if typeSize.isAccessibilitySize {
                levelList(levels)
            } else {
                let width = max(TideSpacing.touchTarget, stopSize + TideSpacing.sm) * CGFloat(levels.count)
                ViewThatFits(in: .horizontal) {
                    scale(levels)
                        .frame(minWidth: width, idealWidth: width)
                    levelList(levels)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .sensoryFeedback(.selection, trigger: selection)
    }

    private func levelList(_ levels: [String]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            MetricQuestionHeader(metric: metric) { EmptyView() }
                .padding(.bottom, TideSpacing.xs)
            ForEach(levels.indices, id: \.self) { index in
                option(index, label: levels[index], showsLevelName: true)
            }
        }
    }

    private func scale(_ levels: [String]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            MetricQuestionHeader(metric: metric) {
                // Reserve the widest localized answer so choosing a level never shifts the controls.
                ZStack(alignment: .trailing) {
                    ForEach(levels.indices, id: \.self) { index in
                        Text(levels[index])
                            .opacity(selection == index + 1 ? 1 : 0)
                            .accessibilityHidden(selection != index + 1)
                    }
                }
            }

            HStack(spacing: 0) {
                ForEach(levels.indices, id: \.self) { index in
                    option(index, label: levels[index], showsLevelName: false)
                }
            }
            .padding(.top, TideSpacing.xs)

            HStack(alignment: .top, spacing: TideSpacing.sm) {
                Text(levels.first ?? "")
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(levels.last ?? "")
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .font(.caption)
            .foregroundStyle(TidePalette.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityHidden(true)
        }
        .animation(reduceMotion ? nil : .smooth(duration: 0.22), value: selection)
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
                .foregroundStyle(selected ? metric.color : TidePalette.ink)
                .padding(.vertical, TideSpacing.sm)
                .frame(minHeight: TideSpacing.touchTarget)
                .contentShape(.rect)
            } else {
                scaleStop(value: value, selected: selected)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(metric.title), \(label)")
        .accessibilityHint(selected ? Text("Clears this answer.") : Text(""))
        .accessibilityAddTraits(selected ? [.isSelected] : [])
        .accessibilityIdentifier("metric-\(metric.rawValue)-\(value)")
    }

    private func scaleStop(value: Int, selected: Bool) -> some View {
        HStack(spacing: 0) {
            connector(visible: value > metric.validValues.lowerBound)
            Group {
                if metric == .mood {
                    MoodBloom(level: value)
                        .scaleEffect(selected ? 1.08 : 0.9)
                } else {
                    Text(value, format: .number)
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(selected ? TidePalette.onAccent : TidePalette.ink)
                        .frame(width: stopSize, height: stopSize)
                        .background(selected ? metric.color : metric.color.opacity(0.10), in: .circle)
                }
            }
            .frame(width: stopSize, height: stopSize)
            .overlay {
                if selected {
                    Circle()
                        .strokeBorder(metric.color, lineWidth: differentiateWithoutColor ? 3 : 1.5)
                        .padding(-TideSpacing.xs)
                }
            }
            connector(visible: value < metric.validValues.upperBound)
        }
        .frame(maxWidth: .infinity, minHeight: TideSpacing.touchTarget)
        .contentShape(.rect)
    }

    private func connector(visible: Bool) -> some View {
        Rectangle()
            .fill(metric.color.opacity(visible && metric != .mood ? 0.22 : 0))
            .frame(height: 2)
    }
}
