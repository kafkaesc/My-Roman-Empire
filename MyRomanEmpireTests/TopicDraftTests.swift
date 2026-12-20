//
//  TopicDraftTests.swift
//  MyRomanEmpireTests
//

import Foundation
import SwiftData
import Testing
@testable import MyRomanEmpire

/// `TopicDraft` and the models are main-actor isolated, like the rest of the app.
@MainActor
struct TopicDraftTests {
    /// A fresh, empty in-memory store for each test.
    private let container = ModelContainer.preview(withSampleData: false)
    private var context: ModelContext { container.mainContext }

    // MARK: - Starting a draft

    @Test("A new draft starts with no name and the default emoji")
    func newDraftDefaults() {
        let draft = TopicDraft()

        #expect(draft.isNew)
        #expect(draft.name.isEmpty)
        #expect(draft.emoji == TopicDraft.defaultEmoji)
        #expect(!draft.canSave)
    }

    @Test("Editing a topic starts from its name and emoji")
    func editingDraftCopiesTopic() {
        let topic = Topic(name: "Pizza", emoji: "🍕", sortOrder: 0)

        let draft = TopicDraft(editing: topic)

        #expect(!draft.isNew)
        #expect(draft.name == "Pizza")
        #expect(draft.emoji == "🍕")
    }

    @Test(
        "Only a name with more than spaces can be saved",
        arguments: [
            ("", false),
            ("   ", false),
            ("\n", false),
            ("  Pizza ", true),
        ]
    )
    func canSaveNeedsName(name: String, expected: Bool) {
        var draft = TopicDraft()
        draft.name = name

        #expect(draft.canSave == expected)
    }

    // MARK: - Editing the name

    @Test(
        "An edit that adds a line break and nothing else is the Return key",
        arguments: [
            ("Pizza", "Pizza\n"),
            ("Pizza", "Piz\nza"),
            ("", "\n"),
        ]
    )
    func returnKeyEdit(oldName: String, newName: String) {
        #expect(TopicDraft.nameEdit(from: oldName, to: newName) == .returnKey)
    }

    @Test(
        "Other edits keep the name on one line and within the limit",
        arguments: [
            ("Pizz", "Pizza", "Pizza"),
            ("", "Roman\nEmpire", "Roman Empire"),
            ("", "Roman\n\nEmpire\n", "Roman Empire"),
            ("", "A very long topic name here\n", "A very long topi"),
            ("Sixteen letters!", "Sixteen letters!?", "Sixteen letters!"),
        ]
    )
    func textEdit(oldName: String, newName: String, expectedName: String) {
        #expect(TopicDraft.nameEdit(from: oldName, to: newName) == .text(expectedName))
    }

    // MARK: - Saving

    @Test("Saving a new topic adds it after the others, with the name trimmed")
    func saveNewTopic() throws {
        context.insert(Topic(name: "Pizza", emoji: "🍕", sortOrder: 0))
        context.insert(Topic(name: "Kimchi", emoji: "🐶", sortOrder: 5))
        var draft = TopicDraft()
        draft.name = "  The Roman Empire "

        try draft.save(in: context)

        let topics = try context.fetch(FetchDescriptor<Topic>(sortBy: [SortDescriptor(\.sortOrder)]))
        let added = try #require(topics.last)
        #expect(topics.count == 3)
        #expect(added.name == "The Roman Empire")
        #expect(added.emoji == TopicDraft.defaultEmoji)
        #expect(added.sortOrder == 6)
    }

    @Test("The first topic saved comes first")
    func saveFirstTopic() throws {
        var draft = TopicDraft()
        draft.name = "Pizza"

        try draft.save(in: context)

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

        try draft.save(in: context)

        #expect(try context.fetchCount(FetchDescriptor<Topic>()) == 1)
        #expect(topic.name == "Tacos")
        #expect(topic.emoji == "🌮")
        #expect(topic.sortOrder == 3)
    }

    @Test("Nothing is added once the topic limit is reached")
    func saveAtLimit() throws {
        for order in 0..<Topic.maxCount {
            context.insert(Topic(name: "Topic \(order)", emoji: "🍕", sortOrder: order))
        }
        var draft = TopicDraft()
        draft.name = "One Too Many"

        try draft.save(in: context)

        #expect(try context.fetchCount(FetchDescriptor<Topic>()) == Topic.maxCount)
    }

    @Test("Nothing is saved without a name")
    func saveWithoutName() throws {
        var draft = TopicDraft()
        draft.name = "   "

        try draft.save(in: context)

        #expect(try context.fetchCount(FetchDescriptor<Topic>()) == 0)
    }

    @Test("A saved name is kept within the limit, however it was set")
    func saveKeepsNameWithinLimit() throws {
        var draft = TopicDraft()
        draft.name = "A very long topic name here"

        try draft.save(in: context)

        let topic = try #require(try context.fetch(FetchDescriptor<Topic>()).first)
        #expect(topic.name == "A very long topi")
    }
}
