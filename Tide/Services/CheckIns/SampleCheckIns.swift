#if DEBUG
import Foundation
import SwiftData
import TideShared

@MainActor
enum SampleCheckIns {
    static let isEnabled = CommandLine.arguments.contains("--sample-check-ins")
    static let preferences = UserDefaults(suiteName: "ru.pukhanov.Tide.sample")!

    static func makeContainer() throws -> ModelContainer {
        let schema = CheckInStore.schema
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true,
                                               cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: configuration)
        let context = ModelContext(container)
        let today = TideDay.today
        // These check-ins seed multiple Insights for the debug Journal.
        let samples: [(daysAgo: Int, mood: Int, energy: Int, irritability: Int, restedness: Int, sleep: Int)] = [
            (67, 3, 2, 3, 3, 450),
            (48, 4, 3, 1, 4, 480),
            (26, 3, 2, 2, 3, 465),
            (24, 4, 3, 1, 3, 500),
            (22, 3, 2, 2, 3, 485),
            (20, 4, 3, 2, 3, 470),
            (17, 2, 1, 4, 2, 525),
            (14, 3, 2, 3, 2, 480),
            (13, 4, 4, 2, 3, 405),
            (11, 4, 3, 3, 2, 420),
            (9, 4, 4, 2, 3, 390),
            (7, 5, 5, 1, 4, 400),
            (6, 4, 4, 1, 3, 415),
            (4, 2, 3, 4, 2, 435),
            (3, 4, 4, 3, 3, 390),
            (1, 5, 5, 1, 4, 420),
            (0, 4, 4, 2, 3, 405)
        ]
        for sample in samples {
            let entry = CheckIn(day: today.adding(-sample.daysAgo), mood: sample.mood,
                                energy: sample.energy, irritability: sample.irritability,
                                restedness: sample.restedness, sleep: sample.sleep, revision: 1)
            context.insert(try CheckInRecord(entry))
        }
        try context.save()
        return container
    }
}
#endif
