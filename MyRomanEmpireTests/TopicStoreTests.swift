//
//  TopicStoreTests.swift
//  MyRomanEmpireTests
//

import Foundation
import SwiftData
import Testing

@testable import MyRomanEmpire

/// `TopicStore` and the models are main-actor isolated, like the rest of the app.
@MainActor
struct TopicStoreTests {
    /// A fresh, empty in-memory store for each test.
    private let container = ModelContainer.preview(withSampleData: false)
    private var context: ModelContext { container.mainContext }
    private var store: TopicStore { TopicStore(context: context) }

    // MARK: - Saving

    @Test("Saving a new topic adds it after the others, with the name trimmed")
    func saveNewTopic() throws {
        context.insert(Topic(name: "Pizza", emoji: "🍕", sortOrder: 0))
        context.insert(Topic(name: "Kimchi", emoji: "🐶", sortOrder: 5))
        var draft = TopicDraft()
        draft.name = "  The Roman Empire "

        try store.save(draft)

        let topics = try context.fetch(
            FetchDescriptor<Topic>(sortBy: [SortDescriptor(\.sortOrder)]))
        let added = try #require(topics.last)
        #expect(topics.count == 3)
        #expect(added.name == "The Roman Empire")
        #expect(added.emoji == TopicDraft.defaultEmoji)
        #expect(added.sortOrder == 6)
        #expect(!context.hasChanges)
    }

    @Test("The first topic saved comes first")
    func saveFirstTopic() throws {
        var draft = TopicDraft()
        draft.name = "Pizza"

        try store.save(draft)

        let topic = try #require(try context.fetch(FetchDescriptor<Topic>()).first)
        #expect(topic.sortOrder == 0)
    }

    @Test("Saving an edit changes the topic in place")
    func saveEditedTopic() throws {
        let topic = Topic(name: "Pizza", emoji: "🍕", sortOrder: 3)
        context.insert(topic)
        var draft = TopicDraft(editing: topic)
        draft.name = " Tacos "
        draft.emoji = "🌮"

        try store.save(draft)

        #expect(try context.fetchCount(FetchDescriptor<Topic>()) == 1)
        #expect(topic.name == "Tacos")
        #expect(topic.emoji == "🌮")
        #expect(topic.sortOrder == 3)
        #expect(!context.hasChanges)
    }

    @Test("Nothing is added once the topic limit is reached")
    func saveAtLimit() throws {
        for order in 0..<Topic.maxCount {
            context.insert(Topic(name: "Topic \(order)", emoji: "🍕", sortOrder: order))
        }
        var draft = TopicDraft()
        draft.name = "One Too Many"

        try store.save(draft)

        #expect(try context.fetchCount(FetchDescriptor<Topic>()) == Topic.maxCount)
    }

    @Test("Nothing is saved without a name")
    func saveWithoutName() throws {
        var draft = TopicDraft()
        draft.name = "   "

        try store.save(draft)

        #expect(try context.fetchCount(FetchDescriptor<Topic>()) == 0)
    }

    @Test("A saved name is kept within the limit, however it was set")
    func saveKeepsNameWithinLimit() throws {
        var draft = TopicDraft()
        draft.name = "A very long topic name here"

        try store.save(draft)

        let topic = try #require(try context.fetch(FetchDescriptor<Topic>()).first)
        #expect(topic.name == "A very long topi")
    }

    // MARK: - Deleting

    @Test("Deleting a topic deletes its thoughts too, and leaves the other topics")
    func deleteTopic() throws {
        let pizza = Topic(name: "Pizza", emoji: "🍕", sortOrder: 0)
        let kimchi = Topic(name: "Kimchi", emoji: "🐶", sortOrder: 1)
        context.insert(pizza)
        context.insert(kimchi)
        for topic in [pizza, pizza, kimchi] {
            let event = ThoughtEvent()
            context.insert(event)
            topic.events.append(event)
        }
        try context.save()

        try store.delete(pizza)

        let topics = try context.fetch(FetchDescriptor<Topic>())
        #expect(topics.map(\.name) == ["Kimchi"])
        #expect(try context.fetchCount(FetchDescriptor<ThoughtEvent>()) == 1)
        #expect(!context.hasChanges)
    }

    // MARK: - Colors

    @Test("A new topic gets the first color no other topic has")
    func newTopicColor() throws {
        context.insert(Topic(name: "Pizza", emoji: "🍕", sortOrder: 0, color: .tyrianPurple))
        context.insert(Topic(name: "Kimchi", emoji: "🐶", sortOrder: 1, color: .egyptianBlue))
        var draft = TopicDraft()
        draft.name = "Tacos"

        try store.save(draft)

        #expect(try topicsInOrder().last?.color == .cinnabar)
    }

    @Test("A deleted topic's color goes to the next new topic")
    func deletedColorIsFree() throws {
        for name in ["Pizza", "Kimchi", "Tacos"] {
            var draft = TopicDraft()
            draft.name = name
            try store.save(draft)
        }
        let kimchi = try #require(try topicsInOrder().first { $0.name == "Kimchi" })
        #expect(kimchi.color == .cinnabar)

        try store.delete(kimchi)
        var draft = TopicDraft()
        draft.name = "Ramen"
        try store.save(draft)

        let colors = try topicsInOrder().map(\.color)
        #expect(colors == [.tyrianPurple, .egyptianBlue, .cinnabar])
    }

    @Test("Topics without a color get the free ones in sort order")
    func assignMissingColors() throws {
        context.insert(Topic(name: "Tacos", emoji: "🌮", sortOrder: 2))
        context.insert(Topic(name: "Pizza", emoji: "🍕", sortOrder: 0))
        context.insert(Topic(name: "Kimchi", emoji: "🐶", sortOrder: 1, color: .tyrianPurple))

        try store.assignMissingColors()

        let colors = try topicsInOrder().map(\.color)
        #expect(colors == [.cinnabar, .tyrianPurple, .egyptianBlue])
        #expect(!context.hasChanges)
    }

    @Test("A topic keeps its color when the order changes")
    func colorsStayWithTopics() throws {
        let pizza = Topic(name: "Pizza", emoji: "🍕", sortOrder: 0)
        let kimchi = Topic(name: "Kimchi", emoji: "🐶", sortOrder: 1)
        context.insert(pizza)
        context.insert(kimchi)
        try store.assignMissingColors()

        pizza.sortOrder = 1
        kimchi.sortOrder = 0
        try store.assignMissingColors()

        #expect(pizza.color == .tyrianPurple)
        #expect(kimchi.color == .cinnabar)
    }

    /// Every topic, in sort order.
    private func topicsInOrder() throws -> [Topic] {
        try context.fetch(FetchDescriptor<Topic>(sortBy: [SortDescriptor(\.sortOrder)]))
    }
}
