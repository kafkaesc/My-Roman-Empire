//
//  LocalDayTests.swift
//  MyRomanEmpireTests
//

import Foundation
import Testing

@testable import MyRomanEmpire

struct LocalDayTests {
    private let chicago = TimeZone(identifier: "America/Chicago") ?? .gmt

    // MARK: - Reading the day

    @Test(
        "The same moment can fall on different days",
        arguments: [
            // Tuesday evening in Chicago, Wednesday midday in Tokyo.
            ("America/Chicago", "2026-12-15"),
            ("Asia/Tokyo", "2026-12-16"),
        ]
    )
    func sameMomentDifferentDays(identifier: String, expected: String) throws {
        let zone = try #require(TimeZone(identifier: identifier))

        #expect(LocalDay(try date("2026-12-16T03:30:00Z"), in: zone) == (try day(expected)))
    }

    @Test(
        "A day runs from midnight to midnight on the user's clock",
        arguments: [
            ("2026-12-16T05:59:59Z", "2026-12-15"),  // 11:59:59 p.m. in Chicago
            ("2026-12-16T06:00:00Z", "2026-12-16"),  // Midnight
        ]
    )
    func midnightStartsTheDay(instant: String, expected: String) throws {
        #expect(LocalDay(try date(instant), in: chicago) == (try day(expected)))
    }

    @Test(
        "A daylight saving day is still one day",
        arguments: [
            // Chicago springs forward at 2:00 a.m. on March 14, 2027.
            ("2027-03-14T06:00:00Z", "2027-03-14"),  // Midnight, UTC-6
            ("2027-03-14T07:59:00Z", "2027-03-14"),  // 1:59 a.m., UTC-6
            ("2027-03-14T08:01:00Z", "2027-03-14"),  // 3:01 a.m., UTC-5
            ("2027-03-15T04:59:00Z", "2027-03-14"),  // 11:59 p.m., UTC-5
            ("2027-03-15T05:00:00Z", "2027-03-15"),  // Midnight, UTC-5
        ]
    )
    func daylightSavingDay(instant: String, expected: String) throws {
        #expect(LocalDay(try date(instant), in: chicago) == (try day(expected)))
    }

    @Test("A moment before 1970 lands on the day before it")
    func before1970() throws {
        let lastHourOf1969 = LocalDay(try date("1969-12-31T23:00:00Z"), utcOffsetSeconds: 0)

        #expect(lastHourOf1969.daysSince1970 == -1)
        #expect(lastHourOf1969.description == "1969-12-31")
    }

    // MARK: - Weeks and months

    @Test(
        "Reads the weekday, Sunday first",
        arguments: [
            ("2026-12-13", 1),  // Sunday
            ("2026-12-16", 4),  // Wednesday
            ("2026-12-19", 7),  // Saturday
        ]
    )
    func weekday(of text: String, expected: Int) throws {
        #expect(try day(text).weekday == expected)
    }

    @Test(
        "Finds the start of the week for each first weekday",
        arguments: [
            ("2026-12-16", 1, "2026-12-13"),  // Wednesday, weeks from Sunday
            ("2026-12-16", 2, "2026-12-14"),  // Wednesday, weeks from Monday
            ("2026-12-16", 7, "2026-12-12"),  // Wednesday, weeks from Saturday
            ("2026-12-13", 1, "2026-12-13"),  // Sunday, weeks from Sunday
            ("2026-12-13", 2, "2026-12-07"),  // Sunday, weeks from Monday
            ("2027-01-01", 1, "2026-12-27"),  // Friday, back into last year
        ]
    )
    func startOfWeek(of text: String, firstWeekday: Int, expected: String) throws {
        #expect(try day(text).startOfWeek(firstWeekday: firstWeekday) == (try day(expected)))
    }

    @Test(
        "Finds the start of the month",
        arguments: [
            ("2026-12-16", "2026-12-01"),
            ("2027-03-01", "2027-03-01"),
            ("2028-02-29", "2028-02-01"),
        ]
    )
    func startOfMonth(of text: String, expected: String) throws {
        #expect(try day(text).startOfMonth == (try day(expected)))
    }

    // MARK: - Stepping through days

    @Test(
        "Steps across month and year ends",
        arguments: [
            ("2027-02-28", 1, "2027-03-01"),
            ("2028-02-28", 1, "2028-02-29"),  // Leap year
            ("2026-12-31", 1, "2027-01-01"),
            ("2027-03-01", -1, "2027-02-28"),
        ]
    )
    func steps(from text: String, by days: Int, expected: String) throws {
        let start = try day(text)
        let end = try day(expected)

        #expect(start.advanced(by: days) == end)
        #expect(start.distance(to: end) == days)
    }

    @Test("A range of days can be counted and walked through")
    func rangeOfDays() throws {
        let december = try day("2026-12-01")...day("2026-12-31")

        #expect(december.count == 31)
        #expect(december.map(\.dayOfMonth) == Array(1...31))
    }

    @Test("Describes itself as a date")
    func describesAsDate() throws {
        #expect(try day("2026-12-16").description == "2026-12-16")
    }

    // MARK: - Helpers

    private func date(_ iso8601: String) throws -> Date {
        try Date(iso8601, strategy: .iso8601)
    }

    /// The day an ISO 8601 date such as "2026-12-16" names.
    private func day(_ iso8601: String) throws -> LocalDay {
        LocalDay(try date(iso8601 + "T00:00:00Z"), utcOffsetSeconds: 0)
    }
}
