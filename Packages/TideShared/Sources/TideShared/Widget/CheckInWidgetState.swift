import Foundation

public enum CheckInWidgetState {
    private static let group = "group.ru.pukhanov.Tide"
    public static let kind = "TodayCheckIn"
    private static let key = "completedDay"

    public static func isSaved(on day: TideDay) -> Bool {
        UserDefaults(suiteName: group)?.string(forKey: key) == day.key
    }

    /// The extension receives the current day's saved marker only.
    @discardableResult
    public static func update(day: TideDay, saved: Bool) -> Bool {
        guard let defaults = UserDefaults(suiteName: group) else { return false }
        let value = saved ? day.key : nil
        guard defaults.string(forKey: key) != value else { return false }
        defaults.set(value, forKey: key)
        return true
    }
}
