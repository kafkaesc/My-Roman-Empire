//
//  TopicLineupTests.swift
//  MyRomanEmpireTests
//

import Foundation
import SwiftData
import Testing

@testable import MyRomanEmpire

/// The models are main-actor isolated, like the rest of the app.
@MainActor
struct TopicLineupTests {
    /// A fresh, empty in-memory store for each test.
    private let container = ModelContainer.preview(withSampleData: false)

    @Test("With nothing picked, shows every topic in order")
    func showsEveryTopic() {
        let lineup = TopicLineup(topics: insertTopics(), picked: nil)

        #expect(lineup.members.map(\.name) == ["Rome", "Pizza", "Kimchi"])
        #expect(lineup.shown.map(\.name) == ["Rome", "Pizza", "Kimchi"])
    }

    @Test("Shows only the picked topic, and keeps every topic as a member")
    func showsPickedTopic() {
        let topics = insertTopics()

        let lineup = TopicLineup(topics: topics, picked: topics[1])

        #expect(lineup.members.map(\.name) == ["Rome", "Pizza", "Kimchi"])
        #expect(lineup.shown.map(\.name) == ["Pizza"])
    }

    @Test("Matches each value to its topic, with none for a topic filtered out")
    func matchesValues() {
        let topics = insertTopics()
        let all = TopicLineup(topics: topics, picked: nil)
        let pizza = TopicLineup(topics: topics, picked: topics[1])

        #expect(all.members.map { all.value(of: $0, in: [10, 20, 30]) } == [10, 20, 30])
        #expect(pizza.members.map { pizza.value(of: $0, in: [20]) } == [nil, 20, nil])
    }

    @Test("Copies each topic's emoji and color, and gives the shown ones' thoughts")
    func copiesTopics() throws {
        let topics = insertTopics()
        let utc = try #require(TimeZone(identifier: "UTC"))
        let noon = try Date("2026-12-17T12:00:00Z", strategy: .iso8601)
        for _ in 0..<2 {
            let event = ThoughtEvent(timestamp: noon, timeZone: utc)
            container.mainContext.insert(event)
            topics[1].events.append(event)
        }

        let lineup = TopicLineup(topics: topics, picked: topics[1], in: utc)

        #expect(lineup.members.map(\.emoji) == ["🏛️", "🍕", "🐶"])
        #expect(lineup.members.map(\.color) == [.tyrianPurple, .cinnabar, .egyptianBlue])
        let day = LocalDay(noon, in: utc)
        #expect(lineup.shownThoughts.map { $0.thoughts(on: day...day) } == [2])
    }

    /// Rome, Pizza, and Kimchi, in that order, each in its own color.
    private func insertTopics() -> [Topic] {
        let samples = [("Rome", "🏛️"), ("Pizza", "🍕"), ("Kimchi", "🐶")]
        let topics = samples.enumerated().map { index, sample in
            Topic(
                name: sample.0, emoji: sample.1, sortOrder: index,
                color: TopicColor(rawValue: index))
        }
        for topic in topics {
            container.mainContext.insert(topic)
        }
        return topics
    }
}
