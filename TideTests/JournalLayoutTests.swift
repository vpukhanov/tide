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
