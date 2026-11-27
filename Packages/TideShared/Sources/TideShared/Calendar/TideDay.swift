import Foundation

/// A Gregorian calendar day, independent of the time zone used to record it.
public struct TideDay: Codable, Hashable, Comparable, Sendable {
    public let year: Int
    let month: Int
    let day: Int

    public init(_ date: Date, in timeZone: TimeZone = .autoupdatingCurrent) {
        var calendar = Self.calendar
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        year = parts.year ?? 1
        month = parts.month ?? 1
        day = parts.day ?? 1
    }

    public static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    public static var today: Self { Self(Date()) }

    public var key: String { String(format: "%04d-%02d-%02d", year, month, day) }
    public var chartDate: Date { date(in: Self.calendar.timeZone) }

    public func date(in timeZone: TimeZone = .autoupdatingCurrent, hour: Int = 0) -> Date {
        var calendar = Self.calendar
        calendar.timeZone = timeZone
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    public func adding(_ days: Int) -> Self {
        let date = Self.calendar.date(byAdding: .day, value: days, to: chartDate)!
        return Self(date, in: Self.calendar.timeZone)
    }

    public func distance(to other: Self) -> Int {
        Self.calendar.dateComponents([.day], from: chartDate, to: other.chartDate).day ?? 0
    }

    public static func < (lhs: Self, rhs: Self) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    public func formatted(_ style: Date.FormatStyle) -> String {
        var style = style
        style.calendar = Self.calendar
        style.timeZone = Self.calendar.timeZone
        return chartDate.formatted(style)
    }
}
