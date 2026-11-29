import CoreGraphics

enum JournalLayout: Equatable {
    struct Fold {
        let leadingWidth: CGFloat
        let trailingWidth: CGFloat
    }

    case stacked
    case columns(contentWidth: CGFloat, historyWidth: CGFloat)
    case acrossFold
    case besideFold(width: CGFloat, leading: Bool)

    init(width: CGFloat, fold: Fold?, usesAccessibilityText: Bool) {
        let minimumHistoryWidth: CGFloat = 220
        if let fold {
            let padding = TideSpacing.lg * 2
            if !usesAccessibilityText, fold.leadingWidth >= 260 + padding,
               fold.trailingWidth >= minimumHistoryWidth + padding {
                self = .acrossFold
            } else {
                self = .besideFold(width: max(fold.leadingWidth, fold.trailingWidth),
                                   leading: fold.leadingWidth >= fold.trailingWidth)
            }
            return
        }

        let contentWidth = min(max(0, width - TideSpacing.gutter * 2), 1_240)
        let paneWidth = contentWidth - TideSpacing.xl * 2 - 1
        let minimumTrendsWidth: CGFloat = 300
        if !usesAccessibilityText, paneWidth >= minimumTrendsWidth + minimumHistoryWidth {
            self = .columns(contentWidth: contentWidth, historyWidth: min(max(paneWidth * 0.38, minimumHistoryWidth), 390))
        } else {
            self = .stacked
        }
    }
}
