import AppIntents
import SwiftUI
import TideShared
import UserNotifications
import WidgetKit

@main
struct TideApp: App {
    @UIApplicationDelegateAdaptor private var delegate: TideAppDelegate

    var body: some Scene {
        WindowGroup {
            TideRootView(workflow: delegate.checkIns, health: delegate.health, reminder: delegate.reminder)
                .defaultAppStorage(delegate.preferences)
        }
    }
}

final class TideAppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    let usesSampleData: Bool = {
        #if DEBUG
        SampleCheckIns.isEnabled
        #else
        false
        #endif
    }()
    let publishesWidgetState: Bool = {
        #if DEBUG
        !SampleCheckIns.isEnabled || SampleCheckIns.isScreenshot
        #else
        true
        #endif
    }()

    lazy var store: CheckInStore = {
        #if DEBUG
        if usesSampleData {
            return CheckInStore(makeContainer: SampleCheckIns.makeContainer)
        }
        #endif
        return CheckInStore()
    }()
    lazy var preferences: UserDefaults = {
        #if DEBUG
        if usesSampleData { return SampleCheckIns.preferences }
        #endif
        return .standard
    }()
    lazy var reminder: DailyReminder = {
        #if DEBUG
        if usesSampleData { return DailyReminder.sample(store: store, defaults: preferences) }
        #endif
        return DailyReminder(store: store, defaults: preferences)
    }()
    lazy var health: any CheckInHealthAccess = {
        #if DEBUG
        if usesSampleData {
            return SampleHealthAccess(sleepImportEnabled: preferences.bool(forKey: HealthPreference.importSleep))
        }
        #endif
        return HealthAccess()
    }()
    lazy var checkIns = CheckInWorkflow(
        store: store,
        didSaveCheckIn: reminder.checkInSaved,
        refreshReminders: reminder.refresh,
        publishWidgetState: publishesWidgetState ? Self.publishWidgetState : nil,
        writeMood: { [health = self.health, preferences = self.preferences] entry in
            guard preferences.bool(forKey: HealthPreference.shareMood) else { return }
            try await health.shareMood(entry)
        }
    )

    private static func publishWidgetState(on day: TideDay, saved: Bool) {
        if CheckInWidgetState.update(day: day, saved: saved) {
            WidgetCenter.shared.reloadTimelines(ofKind: CheckInWidgetState.kind)
        }
    }

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        // Siri can run a background read before a scene is created.
        let journal = store
        AppDependencyManager.shared.add(dependency: journal)
        if !usesSampleData { UNUserNotificationCenter.current().delegate = self }
        #if DEBUG
        if SampleCheckIns.preparesCheckIn {
            try? CheckInRoute.shared.requestOpen(
                on: TideDay.today.adding(-2),
                answers: CheckInAnswers(mood: 4, energy: 4, sleep: 450)
            )
        }
        #endif
        return true
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        let identifier = notification.request.identifier
        return await reminder.shouldPresent(identifier) ? [.banner, .list, .sound] : []
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse) async {
        guard response.actionIdentifier == UNNotificationDefaultActionIdentifier else { return }
        let identifier = response.notification.request.identifier
        await MainActor.run {
            if DailyReminder.matches(identifier) { CheckInRoute.shared.requestOpen() }
        }
    }
}
