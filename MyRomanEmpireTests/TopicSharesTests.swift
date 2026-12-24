//
//  TopicSharesTests.swift
//  MyRomanEmpireTests
//

import Foundation
import Testing

@testable import MyRomanEmpire

/// Today is Wednesday, December 16, 2026 throughout, so the 13 weeks before
/// it are Sep 16 to Dec 15.
struct TopicSharesTests {
    @Test("Counts each topic over the 13 weeks before today")
    func countsRecentThoughts() throws {
        let first = try topic(
            thoughts: [
                "2026-09-15": 5,  // Before the 13 weeks
                "2026-09-16": 30,
                "2026-12-16": 7,  // Today
            ])
        let second = try topic(thoughts: ["2026-12-15": 10])

        let shares = TopicShares(topics: [first, second], today: try today())

        #expect(shares.thoughts == [30, 10])
        #expect(shares.percents == [75, 25])
    }

    @Test(
        "Percents always add up to 100",
        arguments: [
            ([5, 5, 5], [34, 33, 33]),
            ([11, 11, 11, 8], [27, 27, 27, 19]),
            ([1, 2, 7], [10, 20, 70]),
        ]
    )
    func percentsAddUp(counts: [Int], expected: [Int]) throws {
        let topics = try counts.map { try topic(thoughts: ["2026-12-01": $0]) }

        #expect(TopicShares(topics: topics, today: try today()).percents == expected)
    }

    @Test("There are no percents with fewer than 10 thoughts")
    func tooFewThoughts() throws {
        let topics = try [5, 4].map { try topic(thoughts: ["2026-12-01": $0]) }

        let shares = TopicShares(topics: topics, today: try today())

        #expect(shares.thoughts == [5, 4])
        #expect(shares.percents == nil)
    }

    // MARK: - Helpers

    private func today() throws -> LocalDay {
        try day("2026-12-16")
    }

    private func topic(thoughts: [String: Int]) throws -> TopicThoughts {
        let records = try thoughts.flatMap { text, count in
            let noon = try Date(text + "T12:00:00Z", strategy: .iso8601)
            let record = ThoughtRecord(timestamp: noon, utcOffsetSeconds: 0)
            return Array(repeating: record, count: count)
        }
        return TopicThoughts(firstDay: try day("2026-01-01"), records: records)
    }

    /// The day an ISO 8601 date such as "2026-12-16" names.
    private func day(_ iso8601: String) throws -> LocalDay {
        LocalDay(try Date(iso8601 + "T00:00:00Z", strategy: .iso8601), utcOffsetSeconds: 0)
    }
}
