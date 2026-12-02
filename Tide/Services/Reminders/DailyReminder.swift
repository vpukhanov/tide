import Foundation
import Observation
import TideShared
import UserNotifications

@MainActor
@Observable
final class DailyReminder {
    enum Status {
        case ready, needsPermission, failed
    }

    private static let prefix = "daily-check-in."
    private static let enabledKey = "dailyReminderEnabled"
    private static let timeKey = "dailyReminderMinuteOfDay"
    private static let timeSensitiveKey = "dailyReminderTimeSensitive"
    // Keep the queue below the system limit and refill it whenever Tide becomes active.
    private static let scheduledDays = 60

    private let store: CheckInStore
    private let defaults: UserDefaults
    private let center: any ReminderNotificationCenter
    private let now: @MainActor () -> Date
    private let calendar: @MainActor () -> Calendar
    @ObservationIgnored private var permissionTask: Task<Void, Never>?
    @ObservationIgnored private var updateTask: Task<Void, Never>?
    @ObservationIgnored private var needsUpdate = false

    private(set) var isEnabled: Bool
    private(set) var isRequestingPermission = false
    private(set) var status = Status.ready
    var minuteOfDay: Int {
        didSet {
            guard minuteOfDay != oldValue else { return }
            defaults.set(minuteOfDay, forKey: Self.timeKey)
            refresh()
        }
    }
    var isTimeSensitive: Bool {
        didSet {
            guard isTimeSensitive != oldValue else { return }
            defaults.set(isTimeSensitive, forKey: Self.timeSensitiveKey)
            refresh()
        }
    }

    convenience init(store: CheckInStore, defaults: UserDefaults = .standard) {
        self.init(store: store, defaults: defaults, center: UNUserNotificationCenter.current())
    }

    init(store: CheckInStore, defaults: UserDefaults, center: any ReminderNotificationCenter,
         now: @escaping @MainActor () -> Date = { .now },
         calendar: @escaping @MainActor () -> Calendar = { .current }) {
        self.store = store
        self.defaults = defaults
        self.center = center
        self.now = now
        self.calendar = calendar
        isEnabled = defaults.bool(forKey: Self.enabledKey)
        isTimeSensitive = defaults.bool(forKey: Self.timeSensitiveKey)
        let savedTime = defaults.object(forKey: Self.timeKey).map { _ in defaults.integer(forKey: Self.timeKey) }
        minuteOfDay = savedTime.flatMap { (0..<24 * 60).contains($0) ? $0 : nil } ?? 20 * 60
    }

    #if DEBUG
    static func sample(store: CheckInStore, defaults: UserDefaults) -> DailyReminder {
        DailyReminder(store: store, defaults: defaults, center: SampleReminderNotificationCenter())
    }
    #endif

    func setEnabled(_ enabled: Bool) {
        guard enabled != isEnabled else { return }
        isEnabled = enabled
        defaults.set(enabled, forKey: Self.enabledKey)
        status = .ready
        if enabled {
            requestPermission()
        } else {
            refresh()
        }
    }

    func requestPermission() {
        guard isEnabled, !isRequestingPermission else { return }
        isRequestingPermission = true
        permissionTask = Task {
            defer {
                isRequestingPermission = false
                permissionTask = nil
            }
            do {
                _ = try await center.requestAuthorization(options: [.alert, .sound])
                refresh()
            } catch {
                if isEnabled { status = .failed }
            }
        }
    }

    func checkInSaved(on day: TideDay) {
        let identifier = Self.identifier(for: day)
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        center.removeDeliveredNotifications(withIdentifiers: [identifier])
        if isEnabled { refresh() }
    }

    func refresh() {
        needsUpdate = true
        guard updateTask == nil else { return }
        updateTask = Task {
            while needsUpdate {
                needsUpdate = false
                await updateSchedule()
            }
            updateTask = nil
        }
    }

    func waitForUpdates() async {
        await permissionTask?.value
        await updateTask?.value
    }

    static func matches(_ identifier: String) -> Bool {
        identifier.hasPrefix(prefix)
    }

    func shouldPresent(_ identifier: String) -> Bool {
        let today = TideDay(now(), in: calendar().timeZone)
        return isEnabled && !store.loadFailed && identifier == Self.identifier(for: today) && store[today] == nil
    }

    private static func identifier(for day: TideDay) -> String {
        prefix + day.key
    }

    private func updateSchedule() async {
        let pending = await center.pendingNotificationRequests().filter { Self.matches($0.identifier) }
        guard !needsUpdate else { return }
        guard isEnabled else {
            center.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier))
            return
        }

        let authorizationStatus = await center.reminderAuthorizationStatus()
        guard !needsUpdate else { return }
        switch authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            break
        case .notDetermined:
            if !isRequestingPermission { status = .failed }
            return
        default:
            status = .needsPermission
            center.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier))
            return
        }
        guard !store.loadFailed else { return }

        let calendar = calendar()
        let dates = Self.scheduledDates(after: now(), minuteOfDay: minuteOfDay, calendar: calendar) {
            store[$0] != nil
        }
        let identifiers = Set(dates.map { Self.identifier(for: TideDay($0, in: calendar.timeZone)) })
        center.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier).filter {
            !identifiers.contains($0)
        })
        let existing = Dictionary(uniqueKeysWithValues: pending.map { ($0.identifier, $0) })

        let content = UNMutableNotificationContent()
        content.title = String(localized: "Time to check in")
        content.body = String(localized: "Take a moment to log how you’re feeling today.")
        content.sound = .default
        content.interruptionLevel = isTimeSensitive ? .timeSensitive : .active

        var failed = false
        for date in dates {
            guard !needsUpdate else { return }
            let identifier = Self.identifier(for: TideDay(date, in: calendar.timeZone))
            let components = calendar.dateComponents([.era, .year, .month, .day, .hour, .minute, .second],
                                                     from: date)
            let previous = existing[identifier]
            if let previous,
               let trigger = previous.trigger as? UNCalendarNotificationTrigger,
               trigger.dateComponents == components,
               previous.content.title == content.title,
               previous.content.body == content.body,
               previous.content.interruptionLevel == content.interruptionLevel { continue }
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
            do {
                try await center.add(request)
            } catch {
                if previous != nil {
                    center.removePendingNotificationRequests(withIdentifiers: [identifier])
                }
                failed = true
            }
        }
        if !needsUpdate { status = failed ? .failed : .ready }
    }

    static func scheduledDates(after now: Date, minuteOfDay: Int, calendar: Calendar,
                               hasCheckIn: (TideDay) -> Bool) -> [Date] {
        let start = calendar.startOfDay(for: now)
        return (0..<scheduledDays).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: start),
                  !hasCheckIn(TideDay(day, in: calendar.timeZone)),
                  let date = calendar.date(bySettingHour: minuteOfDay / 60, minute: minuteOfDay % 60,
                                           second: 0, of: day),
                  calendar.isDate(date, inSameDayAs: day), date > now else { return nil }
            return date
        }
    }
}
