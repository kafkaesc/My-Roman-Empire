//
//  ArrayAndTopicThoughtsTests.swift
//  MyRomanEmpireTests
//

import Foundation
import Testing

@testable import MyRomanEmpire

struct ArrayAndTopicThoughtsTests {
    @Test("The first day is the earliest topic's, or none without topics")
    func firstDay() throws {
        let topics = [try topic(addedOn: "2026-12-10"), try topic(addedOn: "2026-12-05")]

        #expect(topics.firstDay == (try day("2026-12-05")))
        #expect([TopicThoughts]().firstDay == nil)
    }

    @Test(
        "Counts days from the first topic's day on",
        arguments: [
            ("2026-12-01", "2026-12-16", "2026-12-05"),  // From the first topic's day
            ("2026-12-08", "2026-12-16", "2026-12-08"),  // All of them
        ]
    )
    func countedDays(start: String, end: String, expectedStart: String) throws {
        let topics = [try topic(addedOn: "2026-12-10"), try topic(addedOn: "2026-12-05")]

        let counted = topics.countedDays(in: try day(start)...day(end))

        #expect(counted == (try day(expectedStart)...day(end)))
    }

    @Test("Counts no days before the first topic's day, or without topics")
    func countsNoDays() throws {
        let november = try day("2026-11-01")...day("2026-11-30")

        #expect([try topic(addedOn: "2026-12-05")].countedDays(in: november) == nil)
        #expect([TopicThoughts]().countedDays(in: november) == nil)
    }

    @Test("Adds up the topics' thoughts on the days")
    func addsUpThoughts() throws {
        let topics = [
            try topic(addedOn: "2026-12-01", thoughts: ["2026-12-09", "2026-12-10"]),
            try topic(addedOn: "2026-12-01", thoughts: ["2026-12-10", "2026-12-10", "2026-12-12"]),
        ]

        #expect(topics.thoughts(on: try day("2026-12-10")...day("2026-12-12")) == 4)
        #expect([TopicThoughts]().thoughts(on: try day("2026-12-10")...day("2026-12-12")) == 0)
    }

    // MARK: - Helpers

    /// A topic with a thought at noon for each listed day, repeats included.
    private func topic(addedOn firstDay: String, thoughts: [String] = []) throws -> TopicThoughts {
        let records = try thoughts.map { text in
            let noon = try Date(text + "T12:00:00Z", strategy: .iso8601)
            return ThoughtRecord(timestamp: noon, utcOffsetSeconds: 0)
        }
        return TopicThoughts(firstDay: try day(firstDay), records: records)
    }

    /// The day an ISO 8601 date such as "2026-12-16" names.
    private func day(_ iso8601: String) throws -> LocalDay {
        LocalDay(try Date(iso8601 + "T00:00:00Z", strategy: .iso8601), utcOffsetSeconds: 0)
    }
}
