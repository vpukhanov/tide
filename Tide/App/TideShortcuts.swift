import AppIntents
import TideShared

struct TideShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: OpenCheckInIntent(),
                    phrases: ["Open my check-in in \(.applicationName)",
                              "Check in with \(.applicationName)"],
                    shortTitle: "Daily Check-In",
                    systemImageName: "water.waves")
    }
}
