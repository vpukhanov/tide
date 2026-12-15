import AppIntents
import Charts
import SwiftUI
import TideShared

struct GetTrendIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Recent Trend"
    static let description: IntentDescription? = IntentDescription(
        "Compare one check-in metric over the last two weeks with the previous two weeks."
    )
    static let supportedModes: IntentModes = .background
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresLocalDeviceAuthentication
    static var allowedExecutionTargets: ExecutionTargets { .main }

    @Dependency private var store: CheckInStore
    @Parameter(title: "Metric", description: "The check-in measurement to compare.",
               requestValueDialog: "Which metric would you like to compare?")
    var metric: TrendMetric

    static var parameterSummary: some ParameterSummary {
        Summary("Get recent trend for \(\.$metric)")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<TrendReport> & ProvidesDialog & ShowsSnippetView {
        try store.reloadForIntent()
        let report = TrendReport(metric: metric, entries: store.entries, through: .today)
        return .result(value: report, dialog: "\(report.summary)", view: TrendReportView(report: report))
    }
}

@available(iOS 27.3, *)
extension GetTrendIntent: ToolIntent {}

enum TrendMetric: String, AppEnum {
    case mood, energy, irritability, restedness, sleep

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Metric"
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .mood: "Mood",
        .energy: "Energy",
        .irritability: "Irritability",
        .restedness: "Restedness",
        .sleep: "Sleep"
    ]

    var measurement: Metric {
        switch self {
        case .mood: .mood
        case .energy: .energy
        case .irritability: .irritability
        case .restedness: .restedness
        case .sleep: .sleep
        }
    }
}

struct TrendReport: TransientAppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Recent Trend"
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresLocalDeviceAuthentication

    @Property(title: "Metric") var metric: TrendMetric
    @Property(title: "Trend Summary") var summary: String

    // Render the chart locally. Only the selected metric name and summary are shortcut outputs.
    private(set) var plot: JournalMetricPlot?
    private(set) var days: ClosedRange<TideDay>?

    init() {}

    init(metric: TrendMetric, entries: [CheckIn], through today: TideDay) {
        self.metric = metric
        let measurement = metric.measurement
        let days = today.adding(-27)...today
        self.days = days

        // A paired insight can mention a second, private metric the user never asked for.
        let selected: [CheckIn] = entries.compactMap { entry in
            guard days.contains(entry.day), let value = entry[measurement] else { return nil }
            var answers = CheckInAnswers()
            answers[measurement] = value
            return CheckIn(day: entry.day, answers: answers, revision: entry.revision)
        }
        plot = JournalTrendSeries(entries: selected, days: days).plots.first { $0.metric == measurement }
        if let finding = InsightEngine.observations(in: selected, through: today).first {
            let title = String(localized: finding.title)
            summary = String(localized: "\(title). Tide compared the last two weeks with the previous two.")
        } else if selected.isEmpty {
            summary = String(localized: "No answers for \(measurement.title) in the last 28 days.")
        } else {
            summary = String(localized: "Tide couldn’t identify a clear trend for \(measurement.title) in the last 28 days.")
        }
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(metric.measurement.title)", subtitle: "\(summary)")
    }
}

@available(iOS 27.3, *)
extension TrendReport: SnippetRepresentableEntity {
    static var snippet: some EntitySnippetContent<TrendReport> {
        CardSnippet(supportedFamilies: [.standard]) { report, _ in
            TrendReportView(report: report)
        }
    }
}

private struct TrendReportView: View {
    @Environment(\.locale) private var locale
    @Environment(\.redactionReasons) private var redactionReasons
    let report: TrendReport

    var body: some View {
        let metric = report.metric.measurement
        VStack(alignment: .leading, spacing: TideSpacing.sm) {
            Label(metric.title, systemImage: metric.symbolName)
                .font(.headline)
                .foregroundStyle(metric.color)
            Text(report.summary).font(.subheadline)
            if !redactionReasons.contains(.privacy), let plot = report.plot, let days = report.days,
               !plot.points.isEmpty {
                Chart(plot.points) { point in
                    LineMark(x: .value("Date", point.day.chartDate),
                             y: .value(metric.title, plot.chartValue(point.value)),
                             series: .value("Adjacent days", point.segment))
                        .symbol(.circle)
                        .symbolSize(18)
                        .accessibilityLabel(point.day.formatted(.dateTime.month().day().locale(locale)))
                        .accessibilityValue(metric.display(point.value))
                }
                .foregroundStyle(metric.plotColor)
                .chartXScale(domain: JournalChartDates(days: days).domain)
                .chartYScale(domain: plot.domain)
                .chartXAxis(.hidden)
                .chartYAxis {
                    AxisMarks(values: plot.ticks) { tick in
                        AxisGridLine()
                        AxisValueLabel {
                            if let value = tick.as(Double.self) {
                                if metric == .sleep { Text("\(Int(value))h") }
                                else { Text(Int(value), format: .number) }
                            }
                        }
                    }
                }
                .frame(height: 76)
                Text(days.dateRangeLabel(locale: locale)).font(.caption).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .privacySensitive()
    }
}
