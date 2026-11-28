import SwiftUI
import TideShared

struct JournalPrimaryPane: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var viewportHeight: CGFloat = 0

    let entries: [CheckIn]
    let today: TideDay
    let insights: JournalInsights
    let todaySummary: TodaySummary
    let history: CheckInHistory
    let showCheckIns: Bool
    let inset: CGFloat
    @Binding var trends: JournalTrendSelection

    private enum ScrollTarget { case top }

    var body: some View {
        let highlight = insights.highlight
        ScrollViewReader { scroll in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: TideSpacing.md) {
                    if showCheckIns || highlight != nil {
                        VStack(alignment: .leading, spacing: TideSpacing.lg) {
                            if showCheckIns { todaySummary }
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
                    }
                    if showCheckIns || highlight != nil { TideDivider() }
                    TrendsSection(entries: entries, today: today, viewportHeight: viewportHeight, selection: $trends)
                    if !insights.observations.isEmpty {
                        TideDivider()
                        InsightsSection(insights: insights.observations, inset: inset)
                    }
                    if showCheckIns {
                        TideDivider()
                        history
                    }
                }
                .padding(.horizontal, inset)
                .padding(.top, TideSpacing.lg)
                .padding(.bottom, TideSpacing.xxl)
                .frame(maxWidth: showCheckIns ? 680 : .infinity)
                .frame(maxWidth: .infinity)
            }
            .onScrollGeometryChange(for: CGFloat.self) { geometry in
                geometry.visibleRect.height
            } action: { _, height in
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
}

struct JournalCheckInsPane: View {
    let todaySummary: TodaySummary
    let history: CheckInHistory
    let inset: CGFloat

    var body: some View {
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
}
