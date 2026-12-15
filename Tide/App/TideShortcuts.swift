import AppIntents
import TideShared

struct TideShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: OpenCheckInIntent(),
                    phrases: ["Open my check-in in \(.applicationName)",
                              "Check in with \(.applicationName)"],
                    shortTitle: "Daily Check-In",
                    systemImageName: "water.waves")
        AppShortcut(intent: CheckInStatusIntent(),
                    phrases: ["Did I check in today in \(.applicationName)",
                              "Check my check-in status in \(.applicationName)"],
                    shortTitle: "Check-In Status",
                    systemImageName: "checkmark.circle")
        AppShortcut(intent: OpenYesterdayIntent(),
                    phrases: ["Open yesterday’s check-in in \(.applicationName)",
                              "Check in for yesterday with \(.applicationName)"],
                    shortTitle: "Yesterday’s Check-In",
                    systemImageName: "clock.arrow.circlepath")
        AppShortcut(intent: OpenCheckInOnDateIntent(),
                    phrases: ["Open a check-in by date in \(.applicationName)"],
                    shortTitle: "Check-In by Date",
                    systemImageName: "calendar")
        AppShortcut(intent: GetTrendIntent(),
                    phrases: ["Show my recent trend in \(.applicationName)",
                              "Show my \(\.$metric) trend in \(.applicationName)"],
                    shortTitle: "Recent Trend",
                    systemImageName: "chart.xyaxis.line")
    }
}
