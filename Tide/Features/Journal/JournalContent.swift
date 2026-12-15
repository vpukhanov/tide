import SwiftUI
import TideShared

extension EnvironmentValues {
    @Entry var journalViewport: CGRect = .infinite
}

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
    @Binding var visibleMetrics: Set<Metric>
    let cursor: JournalDaySelection
    @Binding var period: JournalTrendPeriod

    private enum ScrollTarget { case top }

    var body: some View {
        GeometryReader { geometry in
            panes(for: layout(in: geometry))
                .environment(\.journalViewport, geometry.frame(in: .global))
        }
    }

    @ViewBuilder
    private func panes(for layout: JournalLayout) -> some View {
        switch layout {
        case .stacked:
            primaryPane(inset: TideSpacing.lg, includesCheckIns: true)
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
        ScrollViewReader { scroll in
            List {
                VStack(alignment: .leading, spacing: TideSpacing.md) {
                    if includesCheckIns { todaySummary }
                    if let highlight = insights.highlight {
                        Label {
                            Text(highlight.title)
                        } icon: {
                            Image(systemName: "chart.line.uptrend.xyaxis")
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(TidePalette.accent)
                    }
                    if includesCheckIns || insights.highlight != nil { TideDivider() }
                    TrendsSection(entries: entries, medications: medications, today: today,
                                  visibleMetrics: $visibleMetrics, cursor: cursor, period: $period)
                    if !insights.observations.isEmpty {
                        TideDivider()
                        InsightsSection(insights: insights.observations)
                    }
                    if includesCheckIns { TideDivider() }
                }
                .journalRow(inset: inset)
                .id(ScrollTarget.top)
                if includesCheckIns { history(inset: inset) }
            }
            .listStyle(.plain)
            .listSectionSpacing(0)
            .scrollContentBackground(.hidden)
            .frame(maxWidth: includesCheckIns ? 680 : .infinity)
            .frame(maxWidth: .infinity)
            .onChange(of: insights.highlight?.id) { _, id in
                if id != nil {
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) {
                        scroll.scrollTo(ScrollTarget.top, anchor: .top)
                    }
                }
            }
        }
    }

    private func checkInsPane(inset: CGFloat) -> some View {
        List {
            VStack(spacing: TideSpacing.md) {
                todaySummary
                TideDivider()
            }
            .journalRow(inset: inset)
            history(inset: inset)
        }
        .listStyle(.plain)
        .listSectionSpacing(0)
        .scrollContentBackground(.hidden)
    }

    private var todaySummary: some View {
        TodaySummary(day: today, entry: todayEntry, action: checkIn)
    }

    private func history(inset: CGFloat) -> some View {
        CheckInHistory(entries: entries, medications: medications, today: today, selection: cursor, open: openCheckIn,
                       confirmDeletion: confirmDeletion, chooseMonth: chooseHistoryMonth, inset: inset)
    }
}

private extension View {
    func journalRow(inset: CGFloat) -> some View {
        buttonStyle(.plain)
            .listRowInsets(EdgeInsets(top: TideSpacing.sm, leading: inset, bottom: TideSpacing.xs, trailing: inset))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }
}
