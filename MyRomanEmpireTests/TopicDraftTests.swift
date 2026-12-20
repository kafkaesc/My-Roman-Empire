//
//  TopicDraftTests.swift
//  MyRomanEmpireTests
//

import Foundation
import Testing

@testable import MyRomanEmpire

/// `TopicDraft` and the models are main-actor isolated, like the rest of the app.
@MainActor
struct TopicDraftTests {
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
}
