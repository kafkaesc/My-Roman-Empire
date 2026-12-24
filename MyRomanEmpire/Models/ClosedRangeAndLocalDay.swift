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
}
