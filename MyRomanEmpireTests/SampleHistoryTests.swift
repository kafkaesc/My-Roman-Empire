//
//  SampleHistoryTests.swift
//  MyRomanEmpireTests
//

import Foundation
import SwiftData
import Testing

@testable import MyRomanEmpire

/// `SampleHistory` is main-actor isolated, like the rest of the app.
@MainActor
struct SampleHistoryTests {
    private let chicago = TimeZone(identifier: "America/Chicago") ?? .gmt

    @Test("The same end date and seed give the same history")
    func repeatsForSeed() throws {
        let end = try date("2026-12-20T18:00:00Z")
        let first = SampleHistory(endingAt: end, timeZone: chicago)
        let second = SampleHistory(endingAt: end, timeZone: chicago)

        #expect(first.thoughts.map(\.timestamp) == second.thoughts.map(\.timestamp))
        #expect(first.thoughts.map(\.topicIndex) == second.thoughts.map(\.topicIndex))
    }

    @Test("Every thought falls between its topic's creation and the end date")
    func thoughtsWithinTopicLife() throws {
        let end = try date("2026-12-20T18:00:00Z")
        let history = SampleHistory(endingAt: end, timeZone: chicago)

        #expect(!history.thoughts.isEmpty)
        #expect(
            history.thoughts.allSatisfy { thought in
                thought.timestamp >= history.topics[thought.topicIndex].createdAt
                    && thought.timestamp <= end
            })
        #expect(history.thoughts.map(\.timestamp) == history.thoughts.map(\.timestamp).sorted())
    }

    @Test("A week of thoughts is logged in another time zone")
    func tripAbroad() throws {
        let history = SampleHistory(endingAt: try date("2026-12-20T18:00:00Z"), timeZone: chicago)
        let abroad = history.thoughts.filter { $0.timeZone != chicago }

        #expect(!abroad.isEmpty)
        #expect(abroad.allSatisfy { $0.timeZone.identifier == "Europe/Rome" })
    }

    @Test("Inserting the history gives each topic its own thoughts")
    func insertsIntoContext() throws {
        let container = ModelContainer.preview(withSampleData: false)
        let history = SampleHistory(endingAt: try date("2026-12-20T18:00:00Z"), timeZone: chicago)

        container.mainContext.insert(history)

        let topics = try container.mainContext.fetch(
            FetchDescriptor<Topic>(sortBy: [SortDescriptor(\.sortOrder)]))
        let expectedCounts = history.topics.indices.map { index in
            history.thoughts.count { $0.topicIndex == index }
        }
        #expect(topics.map(\.name) == history.topics.map(\.name))
        #expect(topics.map(\.thoughtCount) == expectedCounts)
    }

    private func date(_ iso8601: String) throws -> Date {
        try Date(iso8601, strategy: .iso8601)
    }
}
