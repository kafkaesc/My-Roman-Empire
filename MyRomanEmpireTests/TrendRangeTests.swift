//
//  TrendRangeTests.swift
//  MyRomanEmpireTests
//

import Foundation
import Testing

@testable import MyRomanEmpire

struct TrendRangeTests {
    @Test(
        "Each range has its number of bars",
        arguments: [
            (TrendRange.week, 7),
            (.month, 30),
            (.sixMonths, 26),
            (.year, 12),
        ]
    )
    func barCount(range: TrendRange, expected: Int) throws {
        #expect(range.periods(endingOn: try day("2026-12-16")).count == expected)
    }

    @Test(
        "Bars run oldest first, without gaps or overlaps, and end today",
        arguments: TrendRange.allCases,
        [
            "2026-12-13",  // A Sunday
            "2026-12-16",  // A Wednesday
            "2027-03-01",  // The first of a month
        ]
    )
    func barsAreContiguous(range: TrendRange, todayText: String) throws {
        let today = try day(todayText)
        // Weeks from Monday, so the Sunday ends a week.
        let periods = range.periods(endingOn: today, firstWeekday: 2)

        #expect(periods.last?.upperBound == today)
        for (earlier, later) in zip(periods, periods.dropFirst()) {
            #expect(later.lowerBound == earlier.upperBound.advanced(by: 1))
        }
    }

    @Test(
        "W and M have a bar a day",
        arguments: [
            (TrendRange.week, "2026-12-10"),
            (.month, "2026-11-17"),
        ]
    )
    func dailyBars(range: TrendRange, firstDay: String) throws {
        let periods = range.periods(endingOn: try day("2026-12-16"))

        #expect(periods.allSatisfy { $0.count == 1 })
        #expect(periods.first?.lowerBound == (try day(firstDay)))
    }

    @Test(
        "6M has a bar a week, from the first weekday, with this week so far",
        arguments: [
            (1, "2026-06-21", "2026-12-13"),  // Weeks from Sunday
            (2, "2026-06-22", "2026-12-14"),  // Weeks from Monday
        ]
    )
    func weeklyBars(firstWeekday: Int, firstStart: String, lastStart: String) throws {
        let periods = TrendRange.sixMonths.periods(
            endingOn: try day("2026-12-16"), firstWeekday: firstWeekday)

        #expect(periods.first == (try day(firstStart)...day(firstStart).advanced(by: 6)))
        #expect(periods.last == (try day(lastStart)...day("2026-12-16")))
        #expect(periods.dropLast().allSatisfy { $0.count == 7 })
        #expect(periods.allSatisfy { $0.lowerBound.weekday == firstWeekday })
    }

    @Test("6M's last bar is only today when today starts a week")
    func weekStartingToday() throws {
        let sunday = try day("2026-12-13")
        let periods = TrendRange.sixMonths.periods(endingOn: sunday, firstWeekday: 1)

        #expect(periods.last == sunday...sunday)
        #expect(periods.dropLast().last == (try day("2026-12-06")...day("2026-12-12")))
    }

    @Test("Y has a bar a month, with this month so far")
    func monthlyBars() throws {
        let periods = TrendRange.year.periods(endingOn: try day("2026-12-16"))

        #expect(periods.first == (try day("2026-01-01")...day("2026-01-31")))
        #expect(periods[1] == (try day("2026-02-01")...day("2026-02-28")))
        #expect(periods.last == (try day("2026-12-01")...day("2026-12-16")))
        #expect(periods.allSatisfy { $0.lowerBound.dayOfMonth == 1 })
    }

    @Test("Y's last bar is only today on the first of a month")
    func monthStartingToday() throws {
        let firstOfMarch = try day("2027-03-01")
        let periods = TrendRange.year.periods(endingOn: firstOfMarch)

        #expect(periods.first == (try day("2026-04-01")...day("2026-04-30")))
        #expect(periods.last == firstOfMarch...firstOfMarch)
        #expect(periods.dropLast().last == (try day("2027-02-01")...day("2027-02-28")))
    }

    @Test("Recent days are the 13 full weeks before today")
    func recentDays() throws {
        let days = TrendRange.recentDays(before: try day("2026-12-16"))

        #expect(days == (try day("2026-09-16")...day("2026-12-15")))
        #expect(days.count == 91)
    }

    // MARK: - Helpers

    /// The day an ISO 8601 date such as "2026-12-16" names.
    private func day(_ iso8601: String) throws -> LocalDay {
        LocalDay(try Date(iso8601 + "T00:00:00Z", strategy: .iso8601), utcOffsetSeconds: 0)
    }
}
