//
//  ThoughtTimesTests.swift
//  MyRomanEmpireTests
//

import Foundation
import Testing

@testable import MyRomanEmpire

/// Today is Wednesday, December 16, 2026 throughout, so the 13 weeks before
/// it are Sep 16 to Dec 15.
struct ThoughtTimesTests {
    @Test("Counts each hour over the 13 weeks before today")
    func countsByHour() throws {
        let topic = try topic(
            addedOn: "2026-01-01",
            thoughts: [
                ("2026-09-15", 9, 5),  // Before the 13 weeks
                ("2026-09-16", 9, 2),
                ("2026-12-15", 21, 3),
                ("2026-12-16", 21, 4),  // Today
            ])

        let times = ThoughtTimes(topics: [topic], today: try today())

        #expect(times.byHour[9] == [2])
        #expect(times.byHour[21] == [3])
        #expect(times.byHour.joined().reduce(0, +) == 5)
    }

    @Test("Counts each topic's hours separately")
    func countsTopicsByHour() throws {
        let first = try topic(addedOn: "2026-01-01", thoughts: [("2026-12-01", 8, 1)])
        let second = try topic(addedOn: "2026-01-01", thoughts: [("2026-12-01", 8, 2)])

        let times = ThoughtTimes(topics: [first, second], today: try today())

        #expect(times.byHour[8] == [1, 2])
    }

    @Test(
        "Finds the two busiest hours in a row, the earlier on a tie",
        arguments: [
            ([(21, 10), (22, 10), (12, 5)], 21),
            ([(23, 10), (0, 10), (12, 5)], 23),  // Running past midnight
            ([(21, 10), (22, 10), (8, 10), (9, 10)], 8),  // A tie
        ]
    )
    func peakHour(hours: [(Int, Int)], expected: Int) throws {
        let topic = try topic(
            addedOn: "2026-01-01", thoughts: hours.map { ("2026-12-01", $0.0, $0.1) })

        #expect(ThoughtTimes(topics: [topic], today: try today()).peakHour == expected)
    }

    @Test("Averages each weekday from when the first topic was added")
    func weekdays() throws {
        // Dec 2 to 15 has two of each weekday.
        let topic = try topic(
            addedOn: "2026-12-02",
            thoughts: [("2026-12-06", 12, 10), ("2026-12-13", 12, 10), ("2026-12-07", 12, 4)])

        let times = ThoughtTimes(topics: [topic], today: try today())

        #expect(times.byWeekday[0] == [10])  // Sundays
        #expect(times.byWeekday[1] == [2])  // Mondays
        #expect(times.busiestWeekday == 1)
    }

    @Test(
        "Names no busiest times without enough thoughts and days",
        arguments: [
            ("2026-01-01", 19),  // Too few thoughts
            ("2026-12-03", 30),  // Only 13 days
        ]
    )
    func notEnough(addedOn firstDay: String, count: Int) throws {
        let topic = try topic(addedOn: firstDay, thoughts: [("2026-12-10", 21, count)])

        let times = ThoughtTimes(topics: [topic], today: try today())

        #expect(times.peakHour == nil)
        #expect(times.busiestWeekday == nil)
        #expect(times.byHour[21] == [count])
    }

    // MARK: - Helpers

    private func today() throws -> LocalDay {
        try day("2026-12-16")
    }

    /// A topic with thoughts given as a day, an hour, and how many.
    private func topic(addedOn firstDay: String, thoughts: [(String, Int, Int)]) throws
        -> TopicThoughts
    {
        let records = try thoughts.flatMap { day, hour, count in
            let hourText = hour < 10 ? "0\(hour)" : "\(hour)"
            let time = try Date(day + "T\(hourText):30:00Z", strategy: .iso8601)
            let record = ThoughtRecord(timestamp: time, utcOffsetSeconds: 0)
            return Array(repeating: record, count: count)
        }
        return TopicThoughts(firstDay: try self.day(firstDay), records: records)
    }

    /// The day an ISO 8601 date such as "2026-12-16" names.
    private func day(_ iso8601: String) throws -> LocalDay {
        LocalDay(try Date(iso8601 + "T00:00:00Z", strategy: .iso8601), utcOffsetSeconds: 0)
    }
}
