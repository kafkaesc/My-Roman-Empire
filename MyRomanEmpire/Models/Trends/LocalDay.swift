//
//  LocalDay.swift
//  MyRomanEmpire
//

import Foundation

/// A day on the user's clock, wherever they were. The same moment can be
/// Tuesday night in Chicago and Wednesday in Tokyo.
///
/// Counted in whole days since January 1, 1970, so comparing and stepping
/// through days is plain arithmetic, untouched by time zones or daylight
/// saving. Nonisolated, so Trends can do its math off the main actor.
nonisolated struct LocalDay: Hashable, Strideable, CustomStringConvertible {
    private static let secondsPerDay = 86_400.0

    /// A Gregorian calendar in UTC, where every day is 24 hours, for reading
    /// a day's weekday and date.
    private static let utcCalendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()

    let daysSince1970: Int

    init(daysSince1970: Int) {
        self.daysSince1970 = daysSince1970
    }

    /// The day on a clock `utcOffsetSeconds` from UTC at `date`.
    init(_ date: Date, utcOffsetSeconds: Int) {
        let localSeconds = date.timeIntervalSince1970 + Double(utcOffsetSeconds)
        // Rounded down, so moments before 1970 land on the day before, not
        // after.
        daysSince1970 = Int((localSeconds / Self.secondsPerDay).rounded(.down))
    }

    /// The day on the clock in `timeZone` at `date`, such as today with
    /// `.now` and `.current`.
    init(_ date: Date, in timeZone: TimeZone) {
        self.init(date, utcOffsetSeconds: timeZone.secondsFromGMT(for: date))
    }

    /// 1 for Sunday through 7 for Saturday, as `Calendar` numbers them.
    var weekday: Int { Self.utcCalendar.component(.weekday, from: utcMidnight) }

    /// 1 for the first of the month.
    var dayOfMonth: Int { Self.utcCalendar.component(.day, from: utcMidnight) }

    var startOfMonth: LocalDay { advanced(by: 1 - dayOfMonth) }

    /// Such as "2026-12-20".
    var description: String { utcMidnight.formatted(.iso8601.year().month().day()) }

    /// The first day of this day's week, for weeks that start on
    /// `firstWeekday`, numbered as in `weekday`.
    func startOfWeek(firstWeekday: Int) -> LocalDay {
        advanced(by: -((weekday - firstWeekday + 7) % 7))
    }

    static func < (lhs: LocalDay, rhs: LocalDay) -> Bool {
        lhs.daysSince1970 < rhs.daysSince1970
    }

    func distance(to other: LocalDay) -> Int {
        other.daysSince1970 - daysSince1970
    }

    func advanced(by days: Int) -> LocalDay {
        LocalDay(daysSince1970: daysSince1970 + days)
    }

    /// The day's start in UTC, where `utcCalendar` reads the same date.
    private var utcMidnight: Date {
        Date(timeIntervalSince1970: Double(daysSince1970) * Self.secondsPerDay)
    }
}
