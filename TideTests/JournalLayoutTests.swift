import CoreGraphics
import Testing
@testable import Tide

struct JournalLayoutTests {
    @Test func flatLayoutSwitchesAtTheMinimumPaneWidths() {
        #expect(JournalLayout(width: 616, fold: nil, usesAccessibilityText: false) == .stacked)
        #expect(JournalLayout(width: 617, fold: nil, usesAccessibilityText: false)
                == .columns(contentWidth: 569, historyWidth: 220))
        #expect(JournalLayout(width: 1_400, fold: nil, usesAccessibilityText: false)
                == .columns(contentWidth: 1_240, historyWidth: 390))
        #expect(JournalLayout(width: 1_400, fold: nil, usesAccessibilityText: true) == .stacked)
    }

    @Test func foldedLayoutUsesBothSidesOnlyWhenTheyCanFit() {
        let enough = JournalLayout.Fold(leadingWidth: 292, trailingWidth: 252)
        #expect(JournalLayout(width: 600, fold: enough, usesAccessibilityText: false) == .acrossFold)
        #expect(JournalLayout(width: 600, fold: enough, usesAccessibilityText: true)
                == .besideFold(width: 292, leading: true))

        let narrowLeading = JournalLayout.Fold(leadingWidth: 280, trailingWidth: 300)
        #expect(JournalLayout(width: 600, fold: narrowLeading, usesAccessibilityText: false)
                == .besideFold(width: 300, leading: false))
    }
}

struct ChartTooltipPlacementTests {
    private let size = CGSize(width: 95, height: 24)

    @Test func fitsBothDateExtremesAndClearsTheStackedHeading() {
        let bounds = CGRect(x: 0, y: -110, width: 224, height: 450)
        for x: CGFloat in [0, 112, 224] {
            let offset = ChartTooltipPlacement.offset(for: size, at: x, width: bounds.width,
                                                       row: -40...80, viewport: bounds)
            #expect(offset.width >= 0)
            #expect(offset.width + size.width <= bounds.width)
            #expect(offset.height + size.height < -40)
        }
    }

    @Test func flipsBelowTheChartWhenScrolledUnderTheToolbar() {
        let bounds = CGRect(x: 0, y: 60, width: 340, height: 530)
        let offset = ChartTooltipPlacement.offset(for: size, at: 125, width: bounds.width,
                                                   row: 0...81, viewport: bounds)
        #expect(offset.height > 81)
        #expect(offset.width + size.width / 2 == 125)
    }

    @Test func keepsAMultilineMedicationCalloutInsideAShortViewport() {
        let bounds = CGRect(x: 0, y: -75, width: 260, height: 250)
        let callout = CGSize(width: 245, height: 195)
        let offset = ChartTooltipPlacement.offset(for: callout, at: 244, width: bounds.width,
                                                   row: 0...81, viewport: bounds)
        #expect(bounds.contains(CGRect(origin: CGPoint(x: offset.width, y: offset.height), size: callout)))
    }
}
