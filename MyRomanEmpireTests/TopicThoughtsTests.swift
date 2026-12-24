//
//  TopicThoughtsTests.swift
//  MyRomanEmpireTests
//

import Foundation
import Testing

@testable import MyRomanEmpire

struct TopicThoughtsTests {
    @Test("Counts the thoughts on a run of days")
    func countsThoughts() throws {
        let records = try ["2026-12-09", "2026-12-10", "2026-12-10", "2026-12-12"].map { text in
            let noon = try Date(text + "T12:00:00Z", strategy: .iso8601)
            return ThoughtRecord(timestamp: noon, utcOffsetSeconds: 0)
        }
        let topic = TopicThoughts(firstDay: try day("2026-12-01"), records: records)

        #expect(topic.thoughts(on: try day("2026-12-10")...day("2026-12-12")) == 3)
        #expect(topic.thoughts(on: try day("2026-12-11")...day("2026-12-11")) == 0)
    }

    @Test("Counts the thoughts in each hour over a run of days")
    func countsByHour() throws {
        let records = try ["2026-12-09T21:10:00Z", "2026-12-10T21:50:00Z", "2026-12-10T08:00:00Z"]
            .map { ThoughtRecord(timestamp: try Date($0, strategy: .iso8601), utcOffsetSeconds: 0) }
        let topic = TopicThoughts(firstDay: try day("2026-12-01"), records: records)

        let byHour = topic.thoughtsByHour(on: try day("2026-12-09")...day("2026-12-10"))

        #expect(byHour.count == 24)
        #expect(byHour[8] == 1)
        #expect(byHour[21] == 2)
        #expect(byHour.reduce(0, +) == 3)
    }

    @Test(
        "Starts on the day the topic was added, or the first thought's day if earlier",
        arguments: [
            ("2026-12-14", "2026-12-14"),  // Added before the thought
            ("2026-12-16", "2026-12-15"),  // Added on Dec 16, read in Tokyo
        ]
    )
    func firstDay(addedOn: String, expected: String) throws {
        // 10 p.m. on Dec 15 in Chicago, where it was logged.
        let thought = ThoughtRecord(
            timestamp: try Date("2026-12-16T04:00:00Z", strategy: .iso8601),
            utcOffsetSeconds: -6 * 3_600)
        let topic = TopicThoughts(firstDay: try day(addedOn), records: [thought])

        #expect(topic.firstDay == (try day(expected)))
    }

    @Test("With no thoughts, starts on the day the topic was added")
    func firstDayWithoutThoughts() throws {
        let topic = TopicThoughts(firstDay: try day("2026-12-16"), records: [])

        #expect(topic.firstDay == (try day("2026-12-16")))
    }

    /// The day an ISO 8601 date such as "2026-12-16" names.
    private func day(_ iso8601: String) throws -> LocalDay {
        LocalDay(try Date(iso8601 + "T00:00:00Z", strategy: .iso8601), utcOffsetSeconds: 0)
    }
}
