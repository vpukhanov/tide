import Foundation

public enum CheckInWidgetState {
    private static let group = "group.ru.pukhanov.Tide"
    public static let kind = "TodayCheckIn"
    private static let key = "completedDay"

    public static func isComplete(on day: TideDay) -> Bool {
        UserDefaults(suiteName: group)?.string(forKey: key) == day.key
    }

    /// The extension receives the current day's completion marker only.
    @discardableResult
    public static func update(day: TideDay, complete: Bool) -> Bool {
        guard let defaults = UserDefaults(suiteName: group) else { return false }
        let value = complete ? day.key : nil
        guard defaults.string(forKey: key) != value else { return false }
        defaults.set(value, forKey: key)
        return true
    }
}
