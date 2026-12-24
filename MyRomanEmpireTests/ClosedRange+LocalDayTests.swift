//
//  ClosedRange+LocalDayTests.swift
//  MyRomanEmpireTests
//

import Foundation
import Testing

@testable import MyRomanEmpire

struct ClosedRangeLocalDayTests {
    @Test(
        "Keeps only the days from a given day on",
        arguments: [
            ("2026-12-01", "2026-12-10", "2026-12-31"),  // Before the days: all of them
            ("2026-12-15", "2026-12-15", "2026-12-31"),  // Among them: from that day
            ("2026-12-31", "2026-12-31", "2026-12-31"),  // The last day only
        ]
    )
    func startingFrom(text: String, expectedStart: String, expectedEnd: String) throws {
        let days = try day("2026-12-10")...day("2026-12-31")

        #expect(days.starting(from: try day(text)) == (try day(expectedStart)...day(expectedEnd)))
    }

    @Test("Keeps nothing when every day comes before the given one")
    func startingAfterTheDays() throws {
        let days = try day("2026-12-10")...day("2026-12-31")

        #expect(days.starting(from: try day("2027-01-01")) == nil)
    }

    /// The day an ISO 8601 date such as "2026-12-16" names.
    private func day(_ iso8601: String) throws -> LocalDay {
        LocalDay(try Date(iso8601 + "T00:00:00Z", strategy: .iso8601), utcOffsetSeconds: 0)
    }
}
