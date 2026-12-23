#if DEBUG
import Foundation
import SwiftData
import TideShared

@MainActor
enum SampleCheckIns {
    static let isEnabled = CommandLine.arguments.contains("--sample-check-ins")
        || CommandLine.arguments.contains("--sample-note-check-ins")
        || isScreenshot
    static let isScreenshot = CommandLine.arguments.contains("--screenshot-check-ins")
    static let showsNote = CommandLine.arguments.contains("--sample-note-check-ins") || isScreenshot
    static let preparesCheckIn = CommandLine.arguments.contains("--screenshot-prepare")
    static let preferences = UserDefaults(suiteName: "ru.pukhanov.Tide.sample")!

    static let vitaminDID = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-000000000001")!
    static let magnesiumID = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-000000000002")!

    static func makeContainer() throws -> ModelContainer {
        if isScreenshot { applyScreenshotPreferences() }
        let schema = CheckInStore.schema
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true,
                                               cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: configuration)
        let context = ModelContext(container)
        let today = TideDay.today
        for daysAgo in 0...99 where daysAgo != 2 {
            context.insert(try CheckInRecord(entry(daysAgo: daysAgo, today: today, noteStretch: showsNote,
                                                   medications: medications(daysAgo: daysAgo, screenshot: isScreenshot))))
        }
        try context.save()
        return container
    }

    static func applyScreenshotPreferences() {
        preferences.set(true, forKey: "dailyReminderEnabled")
        preferences.set(20 * 60 + 30, forKey: "dailyReminderMinuteOfDay")
        preferences.set(true, forKey: HealthPreference.importSleep)
        preferences.set(true, forKey: HealthPreference.shareMood)
        preferences.set(false, forKey: "showCheckInSiriTip")
        preferences.set(true, forKey: "didShowNotesDisclaimer")
    }

    static func medications(daysAgo: Int, screenshot: Bool) -> [Medication]? {
        guard screenshot else { return nil }
        let vitaminD = Medication(id: vitaminDID, name: "Vitamin D", amount: 10, unit: "µg")
        if daysAgo == 16 {
            return [vitaminD, Medication(id: magnesiumID, name: "Magnesium", amount: 80, unit: "mg")]
        }
        if daysAgo == 7 {
            return [vitaminD, Medication(id: magnesiumID, name: "Magnesium", amount: 100, unit: "mg")]
        }
        return nil
    }

    static func entry(daysAgo: Int, today: TideDay, noteStretch: Bool, medications: [Medication]? = nil) -> CheckIn {
        let day = today.adding(-daysAgo)
        let earlierStretch = (70...76).contains(daysAgo)
        let currentStretch = noteStretch && daysAgo <= 6
        let inStretch = earlierStretch || currentStretch
        let mood: Int
        if daysAgo == 0 { mood = 4 }
        else if daysAgo == 1 { mood = 5 }
        else { mood = [3, 4, 4, 3, 4][daysAgo % 5] }
        let energy = [3, 3, 4, 3, 2][daysAgo % 5]
        let irritability = [2, 2, 1, 2, 3][daysAgo % 5]
        let restedness = inStretch ? (daysAgo.isMultiple(of: 2) ? 4 : 3) : [3, 2, 3, 4, 3][daysAgo % 5]
        let sleep = inStretch ? 340 : 450 + (daysAgo % 5) * 10 - 20
        return CheckIn(day: day, mood: mood, energy: energy, irritability: irritability,
                       restedness: restedness, sleep: sleep, medications: medications, revision: 1)
    }
}
#endif
