//
//  TrendRange.swift
//  MyRomanEmpire
//

import Foundation

/// How far back a Trends chart looks, and the days each of its bars covers.
///
/// Nonisolated, so Trends can do its math off the main actor.
nonisolated enum TrendRange: CaseIterable {
    /// The last 7 days, a bar for each.
    case week
    /// The last 30 days, a bar for each.
    case month
    /// The last 26 weeks, a bar for each.
    case sixMonths
    /// The last 12 months, a bar for each.
    case year

    /// The days each bar covers, oldest first.
    ///
    /// The last bar ends on `today`, so in 6M and Y it holds only the days
    /// of the week or month so far. Weeks start on `firstWeekday`, numbered
    /// as in `LocalDay.weekday`.
    func periods(
        endingOn today: LocalDay, firstWeekday: Int = Calendar.current.firstWeekday
    ) -> [ClosedRange<LocalDay>] {
        switch self {
        case .week: Self.days(7, endingOn: today)
        case .month: Self.days(30, endingOn: today)
        case .sixMonths: Self.weeks(26, endingOn: today, firstWeekday: firstWeekday)
        case .year: Self.months(12, endingOn: today)
        }
    }

    /// The 13 full weeks before today, which the When and Share cards cover,
    /// so each weekday comes up the same number of times. Today is left out,
    /// since it isn't over yet.
    static func recentDays(before today: LocalDay) -> ClosedRange<LocalDay> {
        today.advanced(by: -13 * 7)...today.advanced(by: -1)
    }

    private static func days(_ count: Int, endingOn today: LocalDay) -> [ClosedRange<LocalDay>] {
        (0..<count).reversed().map { daysBack in
            let day = today.advanced(by: -daysBack)
            return day...day
        }
    }

    private static func weeks(
        _ count: Int, endingOn today: LocalDay, firstWeekday: Int
    ) -> [ClosedRange<LocalDay>] {
        let thisWeek = today.startOfWeek(firstWeekday: firstWeekday)
        return (0..<count).reversed().map { weeksBack in
            let start = thisWeek.advanced(by: -7 * weeksBack)
            return start...min(start.advanced(by: 6), today)
        }
    }

    private static func months(_ count: Int, endingOn today: LocalDay) -> [ClosedRange<LocalDay>] {
        var periods: [ClosedRange<LocalDay>] = []
        var end = today
        for _ in 0..<count {
            let start = end.startOfMonth
            periods.append(start...end)
            end = start.advanced(by: -1)
        }
        return periods.reversed()
    }
}
