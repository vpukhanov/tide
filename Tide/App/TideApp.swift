import SwiftUI
import TideShared
import UserNotifications

@main
struct TideApp: App {
    @UIApplicationDelegateAdaptor private var delegate: TideAppDelegate

    var body: some Scene {
        WindowGroup {
            TideRootView(store: delegate.store, reminder: delegate.reminder, usesSampleData: delegate.usesSampleData)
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

    lazy var store: CheckInStore = {
        #if DEBUG
        if usesSampleData {
            return CheckInStore(makeContainer: SampleCheckIns.makeContainer, publishWidgetState: { _, _ in })
        }
        #endif
        return CheckInStore()
    }()
    lazy var reminder = DailyReminder(store: store)

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        if !usesSampleData { UNUserNotificationCenter.current().delegate = self }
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
