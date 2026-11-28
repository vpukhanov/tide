import SwiftUI
import TideShared

struct JournalLayout<Primary: View, Secondary: View>: View {
    @Environment(\.dynamicTypeSize) private var typeSize

    private let minimumTrendsWidth: CGFloat = 300
    private let minimumCheckInsWidth: CGFloat = 220
    @ViewBuilder let primary: (_ showCheckIns: Bool, _ inset: CGFloat) -> Primary
    @ViewBuilder let secondary: (_ inset: CGFloat) -> Secondary

    var body: some View {
        GeometryReader { geometry in
            if let fold = geometry.reservedRegions(kind: .division).first(where: {
                $0.frame.height > $0.frame.width && $0.frame.minX > 0
                    && $0.frame.maxX < geometry.size.width
            }) {
                foldedLayout(width: geometry.size.width, fold: fold)
            } else {
                flatLayout(width: geometry.size.width)
            }
        }
    }

    @ViewBuilder
    private func flatLayout(width: CGFloat) -> some View {
        let contentWidth = min(max(0, width - TideSpacing.gutter * 2), 1_240)
        let paneWidth = contentWidth - TideSpacing.xl * 2 - 1
        if !typeSize.isAccessibilitySize, paneWidth >= minimumTrendsWidth + minimumCheckInsWidth {
            let listWidth = min(max(paneWidth * 0.38, minimumCheckInsWidth), 390)
            HStack(alignment: .top, spacing: TideSpacing.xl) {
                primary(false, 0)
                Rectangle()
                    .fill(TidePalette.stroke)
                    .frame(width: 1)
                    .accessibilityHidden(true)
                secondary(0)
                    .frame(width: listWidth)
            }
            .frame(width: contentWidth)
            .frame(maxWidth: .infinity)
        } else {
            primary(true, TideSpacing.gutter)
        }
    }

    @ViewBuilder
    private func foldedLayout(width: CGFloat, fold: ReservedRegion) -> some View {
        let leadingWidth = fold.frame.minX - fold.margins.leading
        let trailingWidth = width - fold.frame.maxX - fold.margins.trailing
        let inset = TideSpacing.lg
        let minimumFoldedTrendsWidth: CGFloat = 260
        if !typeSize.isAccessibilitySize,
           leadingWidth >= minimumFoldedTrendsWidth + inset * 2,
           trailingWidth >= minimumCheckInsWidth + inset * 2 {
            ArrangementView {
                primary(false, inset)
            } secondary: {
                secondary(inset)
            }
            .arrangementViewStyle(.split.axes(.horizontal))
        } else {
            primary(true, inset)
                .frame(width: max(leadingWidth, trailingWidth))
                .frame(maxWidth: .infinity, alignment: leadingWidth >= trailingWidth ? .leading : .trailing)
        }
    }
}
