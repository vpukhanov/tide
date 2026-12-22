#if DEBUG
import Foundation
import SwiftData
import TideShared

@MainActor
enum SampleCheckIns {
    static let isEnabled = CommandLine.arguments.contains("--sample-check-ins")
        || CommandLine.arguments.contains("--sample-note-check-ins")
    static let showsNote = CommandLine.arguments.contains("--sample-note-check-ins")
    static let preferences = UserDefaults(suiteName: "ru.pukhanov.Tide.sample")!

    static func makeContainer() throws -> ModelContainer {
        let schema = CheckInStore.schema
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true,
                                               cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: configuration)
        let context = ModelContext(container)
        let today = TideDay.today
        for daysAgo in 0...99 where daysAgo != 2 {
            context.insert(try CheckInRecord(entry(daysAgo: daysAgo, today: today, noteStretch: showsNote)))
        }
        try context.save()
        return container
    }

    static func entry(daysAgo: Int, today: TideDay, noteStretch: Bool) -> CheckIn {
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
                       restedness: restedness, sleep: sleep, revision: 1)
    }
}
#endif
