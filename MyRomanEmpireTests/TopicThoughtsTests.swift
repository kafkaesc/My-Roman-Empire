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

    /// The day an ISO 8601 date such as "2026-12-16" names.
    private func day(_ iso8601: String) throws -> LocalDay {
        LocalDay(try Date(iso8601 + "T00:00:00Z", strategy: .iso8601), utcOffsetSeconds: 0)
    }
}
