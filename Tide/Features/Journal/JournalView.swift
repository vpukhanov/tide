import SwiftUI
import TideShared

struct JournalView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    private let minimumTrendsWidth: CGFloat = 300
    private let minimumCheckInsWidth: CGFloat = 220

    let entries: [CheckIn]
    let today: TideDay
    let todayEntry: CheckIn?
    let highlight: TideInsight?
    let checkIn: () -> Void
    let openCheckIn: (TideDay) -> Void
    let openSettings: () -> Void

    @State private var trends = JournalTrendSelection()
    @State private var historyMonth: TideDay?

    private enum ScrollTarget { case top }

    private var observations: [TideInsight] {
        guard let latest = entries.last else { return [] }
        return InsightEngine.observations(in: entries, through: latest.day)
    }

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
        .background(TidePalette.paper.ignoresSafeArea())
        .navigationTitle("Journal")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                metricsMenu
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Settings", systemImage: "gearshape", action: openSettings)
            }
        }
        .onChange(of: trends.period) { trends.selectedDate = nil }
        .onChange(of: trends.selectedDay) { _, day in
            if let day { historyMonth = day }
        }
        .onChange(of: today) { trends.selectedDate = nil }
    }

    private var metricsMenu: some View {
        Menu("Metrics", systemImage: "line.3.horizontal.decrease") {
            ForEach(Metric.allCases) { metric in
                Toggle(metric.title, isOn: Binding(
                    get: { trends.visibleMetrics.contains(metric) },
                    set: { isVisible in
                        if isVisible {
                            trends.visibleMetrics.insert(metric)
                        } else {
                            trends.visibleMetrics.remove(metric)
                        }
                    }
                ))
                .menuActionDismissBehavior(.disabled)
            }
        }
        .accessibilityIdentifier("trend-metrics")
    }

    @ViewBuilder
    private func flatLayout(width: CGFloat) -> some View {
        let contentWidth = min(max(0, width - TideSpacing.gutter * 2), 1_240)
        let paneWidth = contentWidth - TideSpacing.xl * 2 - 1
        if !typeSize.isAccessibilitySize, paneWidth >= minimumTrendsWidth + minimumCheckInsWidth {
            let listWidth = min(max(paneWidth * 0.38, minimumCheckInsWidth), 390)
            HStack(alignment: .top, spacing: TideSpacing.xl) {
                journalScroll(showCheckIns: false, inset: 0)
                Rectangle()
                    .fill(TidePalette.stroke)
                    .frame(width: 1)
                    .accessibilityHidden(true)
                checkInsScroll(inset: 0)
                    .frame(width: listWidth)
            }
            .frame(width: contentWidth)
            .frame(maxWidth: .infinity)
        } else {
            journalScroll(showCheckIns: true, inset: TideSpacing.gutter)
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
                journalScroll(showCheckIns: false, inset: inset)
            } secondary: {
                checkInsScroll(inset: inset)
            }
            .arrangementViewStyle(.split.axes(.horizontal))
        } else {
            journalScroll(showCheckIns: true, inset: inset)
                .frame(width: max(leadingWidth, trailingWidth))
                .frame(maxWidth: .infinity, alignment: leadingWidth >= trailingWidth ? .leading : .trailing)
        }
    }

    private func journalScroll(showCheckIns: Bool, inset: CGFloat) -> some View {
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
                    TrendsSection(entries: entries, today: today, selection: $trends)
                    let insights = observations
                    if !insights.isEmpty {
                        TideDivider()
                        InsightsSection(insights: insights, inset: inset)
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
            .onChange(of: highlight?.id) { _, id in
                if id != nil {
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) {
                        scroll.scrollTo(ScrollTarget.top, anchor: .top)
                    }
                }
            }
        }
    }

    private func checkInsScroll(inset: CGFloat) -> some View {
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
        CheckInHistory(entries: entries, today: today, selectedDay: trends.selectedDay,
                       monthAnchor: $historyMonth, open: openCheckIn)
    }
}
