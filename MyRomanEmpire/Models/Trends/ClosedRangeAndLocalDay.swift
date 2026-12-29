//
//  ClosedRangeAndLocalDay.swift
//  MyRomanEmpire
//

import Foundation

extension ClosedRange where Bound == LocalDay {
    /// The part of these days from `day` on, or `nil` if they all come before
    /// it, such as the days since a topic was added.
    nonisolated func starting(from day: LocalDay) -> ClosedRange<LocalDay>? {
        let start = Swift.max(lowerBound, day)
        guard start <= upperBound else { return nil }
        return start...upperBound
    }

    /// The same number of days just before these, such as last week for this
    /// week.
    nonisolated var previous: ClosedRange<LocalDay> {
        lowerBound.advanced(by: -count)...lowerBound.advanced(by: -1)
    }

    /// The full weeks before `today` that the When and Share cards cover.
    /// Today is left out, since it isn't over yet.
    nonisolated static func recentDays(before today: LocalDay) -> ClosedRange<LocalDay> {
        today.advanced(by: -7 * recentWeekCount)...today.advanced(by: -1)
    }

    /// About 3 months, in whole weeks so each weekday comes up the same
    /// number of times.
    private nonisolated static var recentWeekCount: Int { 13 }
}
