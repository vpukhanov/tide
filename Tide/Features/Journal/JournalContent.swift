import SwiftUI
import TideShared

struct JournalContent: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    let entries: [CheckIn]
    let today: TideDay
    let todayEntry: CheckIn?
    let insights: JournalInsights
    let medications: MedicationTimeline
    let checkIn: () -> Void
    let openCheckIn: (TideDay) -> Void
    let confirmDeletion: (TideDay) -> Void
    let chooseHistoryMonth: () -> Void
    let visibleMetrics: Set<Metric>
    let cursor: JournalDaySelection
    @Binding var period: JournalTrendPeriod

    @State private var viewportHeight: CGFloat = 0

    private enum ScrollTarget { case top }

    var body: some View {
        GeometryReader { geometry in
            switch layout(in: geometry) {
            case .stacked:
                primaryPane(inset: TideSpacing.gutter, includesCheckIns: true)
            case .columns(let contentWidth, let historyWidth):
                HStack(alignment: .top, spacing: TideSpacing.xl) {
                    primaryPane(inset: 0, includesCheckIns: false)
                    Rectangle()
                        .fill(TidePalette.stroke)
                        .frame(width: 1)
                        .accessibilityHidden(true)
                    checkInsPane(inset: 0)
                        .frame(width: historyWidth)
                }
                .frame(width: contentWidth)
                .frame(maxWidth: .infinity)
            case .acrossFold:
                ArrangementView {
                    primaryPane(inset: TideSpacing.lg, includesCheckIns: false)
                } secondary: {
                    checkInsPane(inset: TideSpacing.lg)
                }
                .arrangementViewStyle(.split.axes(.horizontal))
            case .besideFold(let width, let leading):
                primaryPane(inset: TideSpacing.lg, includesCheckIns: true)
                    .frame(width: width)
                    .frame(maxWidth: .infinity, alignment: leading ? .leading : .trailing)
            }
        }
    }

    private func layout(in geometry: GeometryProxy) -> JournalLayout {
        let width = geometry.size.width
        let region = geometry.reservedRegions(kind: .division).first {
            $0.frame.height > $0.frame.width && $0.frame.minX > 0 && $0.frame.maxX < width
        }
        let fold = region.map {
            JournalLayout.Fold(leadingWidth: max(0, $0.frame.minX - $0.margins.leading),
                               trailingWidth: max(0, width - $0.frame.maxX - $0.margins.trailing))
        }
        return JournalLayout(width: width, fold: fold, usesAccessibilityText: typeSize.isAccessibilitySize)
    }

    private func primaryPane(inset: CGFloat, includesCheckIns: Bool) -> some View {
        let highlight = insights.highlight
        return ScrollViewReader { scroll in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: TideSpacing.md) {
                    if includesCheckIns || highlight != nil {
                        VStack(alignment: .leading, spacing: TideSpacing.lg) {
                            if includesCheckIns { todaySummary }
                            if let highlight {
                                Label {
                                    Text(highlight.title)
                                } icon: {
                                    Image(systemName: "chart.line.uptrend.xyaxis")
                                }
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(TidePalette.accent)
                            }
                        }
                        .id(ScrollTarget.top)
                        TideDivider()
                    }
                    TrendsSection(entries: entries, medications: medications, today: today, viewportHeight: viewportHeight,
                                  visibleMetrics: visibleMetrics, cursor: cursor, period: $period)
                    if !insights.observations.isEmpty {
                        TideDivider()
                        InsightsSection(insights: insights.observations, inset: inset)
                    }
                    if includesCheckIns {
                        TideDivider()
                        history
                    }
                }
                .padding(.horizontal, inset)
                .padding(.top, TideSpacing.lg)
                .padding(.bottom, TideSpacing.xxl)
                .frame(maxWidth: includesCheckIns ? 680 : .infinity)
                .frame(maxWidth: .infinity)
            }
            .onScrollGeometryChange(for: CGFloat.self) { $0.visibleRect.height } action: { _, height in
                viewportHeight = height
            }
            .onChange(of: highlight?.id) { _, id in
                if id != nil {
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) {
                        scroll.scrollTo(ScrollTarget.top, anchor: .top)
                    }
                }
            }
        }
    }

    private func checkInsPane(inset: CGFloat) -> some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: TideSpacing.xl) {
                todaySummary
                history
            }
            .padding(.horizontal, inset)
            .padding(.top, TideSpacing.lg)
            .padding(.bottom, TideSpacing.xxl)
        }
    }

    private var todaySummary: some View {
        TodaySummary(day: today, entry: todayEntry, action: checkIn)
    }

    private var history: some View {
        CheckInHistory(entries: entries, medications: medications, today: today, selection: cursor, open: openCheckIn,
                       confirmDeletion: confirmDeletion, chooseMonth: chooseHistoryMonth)
    }
}
