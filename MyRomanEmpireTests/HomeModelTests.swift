//
//  HomeModelTests.swift
//  MyRomanEmpireTests
//

import Foundation
import SwiftData
import Testing

@testable import MyRomanEmpire

/// `HomeModel` and the models are main-actor isolated, like the rest of the app.
@MainActor
struct HomeModelTests {
    /// A fresh, empty in-memory store for each test.
    private let container = ModelContainer.preview(withSampleData: false)
    private var context: ModelContext { container.mainContext }
    private let model = HomeModel()

    // MARK: - Opening

    @Test("Add Topic opens a new card, and a tile its topic's card")
    func openCards() throws {
        model.openNewCard()
        #expect(model.draft?.isNew == true)

        let other = HomeModel()
        let topic = try insertTopic()
        other.openCard(for: topic)
        #expect(other.draft?.topic == topic)
    }

    @Test("Only one card opens at a time")
    func oneCardAtATime() throws {
        let topic = try insertTopic()
        model.openNewCard()

        model.openCard(for: topic)

        #expect(model.draft?.isNew == true)
    }

    // MARK: - Editing the card

    @Test("Edits reach an open card, but not one that's closed or shrinking")
    func lateEdits() {
        var draft = TopicDraft()
        draft.name = "Pizza"
        model.update(draft)
        #expect(model.draft == nil)

        model.openNewCard()
        model.update(draft)
        #expect(model.draft?.name == "Pizza")

        model.startShrinkingCard()
        draft.name = "Tacos"
        model.update(draft)
        #expect(model.draft?.name == "Pizza")
    }

    @Test("Choosing an emoji sets it and closes the picker, and dismissing keeps the old one")
    func emojiPicker() {
        model.openNewCard()
        model.chooseEmoji()
        #expect(model.isChoosingEmoji)

        model.selectEmoji("🍕")
        #expect(!model.isChoosingEmoji)
        #expect(model.draft?.emoji == "🍕")

        model.chooseEmoji()
        model.dismissEmojiPicker()
        #expect(!model.isChoosingEmoji)
        #expect(model.draft?.emoji == "🍕")
    }

    @Test("The emoji picker opens only over a card, and closes with it")
    func emojiPickerNeedsCard() {
        model.chooseEmoji()
        #expect(!model.isChoosingEmoji)

        model.openNewCard()
        model.chooseEmoji()
        model.closeCard()
        #expect(!model.isChoosingEmoji)
    }

    // MARK: - Saving

    @Test("Saving a new topic closes its card, and gives the next one a new button to grow from")
    func saveNewTopic() throws {
        let morphID = model.addButtonMorphID
        model.openNewCard()
        var draft = try #require(model.draft)
        draft.name = "Pizza"
        model.update(draft)

        try model.saveCard(in: context)

        #expect(!model.isCardOpen)
        #expect(model.addButtonMorphID != morphID)
        #expect(try context.fetch(FetchDescriptor<Topic>()).map(\.name) == ["Pizza"])
    }

    @Test("Saving an edit closes the card and keeps the button's morph ID")
    func saveEdit() throws {
        let topic = try insertTopic()
        let morphID = model.addButtonMorphID
        model.openCard(for: topic)
        var draft = try #require(model.draft)
        draft.name = "Tacos"
        model.update(draft)

        try model.saveCard(in: context)

        #expect(!model.isCardOpen)
        #expect(model.addButtonMorphID == morphID)
        #expect(topic.name == "Tacos")
    }

    @Test("A card without a name stays open, with nothing saved")
    func saveWithoutName() throws {
        model.openNewCard()

        try model.saveCard(in: context)

        #expect(model.isCardOpen)
        #expect(try context.fetchCount(FetchDescriptor<Topic>()) == 0)
    }

    // MARK: - Discarding

    @Test("A discarded new card still shows while it shrinks, then closes")
    func shrinkNewCard() {
        model.openNewCard()

        model.startShrinkingCard()
        #expect(model.isCardShrinking)
        #expect(model.isCardOpen)

        model.finishShrinkingCard()
        #expect(!model.isCardOpen)
        #expect(!model.isCardShrinking)
    }

    @Test("Only a new topic's card shrinks")
    func onlyNewCardsShrink() throws {
        let topic = try insertTopic()
        model.openCard(for: topic)

        model.startShrinkingCard()

        #expect(!model.isCardShrinking)
        #expect(model.draft?.topic == topic)
    }

    @Test("Finishing a shrink closes nothing unless a card is shrinking")
    func finishWithoutShrinking() {
        model.openNewCard()

        model.finishShrinkingCard()

        #expect(model.isCardOpen)
    }

    // MARK: - Edit mode

    @Test("Tapping outside ends edit mode, closes an existing card, and leaves a new one open")
    func tapOutside() throws {
        model.startEditing()
        model.tapOutside()
        #expect(!model.isEditing)

        let topic = try insertTopic()
        model.startEditing()
        model.openCard(for: topic)
        model.tapOutside()
        #expect(!model.isCardOpen)
        #expect(model.isEditing)

        model.openNewCard()
        model.tapOutside()
        #expect(model.draft?.isNew == true)
    }

    @Test("Done closes any card and ends edit mode")
    func done() throws {
        let topic = try insertTopic()
        model.startEditing()
        model.openCard(for: topic)

        model.done()

        #expect(!model.isCardOpen)
        #expect(!model.isEditing)
    }

    @Test("Going to the background ends edit mode, unless a card is open")
    func enterBackground() {
        model.startEditing()
        model.openNewCard()
        model.enterBackground()
        #expect(model.isEditing)

        model.closeCard()
        model.enterBackground()
        #expect(!model.isEditing)
    }

    // MARK: - Deleting

    @Test("A topic deleted from its card departs with it, then is gone with the card closed")
    func deleteFromCard() throws {
        let topic = try insertTopic()
        model.openCard(for: topic)

        model.startDeparture(of: topic)
        #expect(model.departingTopic == topic)
        #expect(model.isCardDeparting)

        model.finishDeparture(in: context)
        #expect(!model.isTopicDeparting)
        #expect(!model.isCardOpen)
        #expect(try context.fetchCount(FetchDescriptor<Topic>()) == 0)
    }

    @Test("A topic deleted from its tile departs alone, and edit mode stays")
    func deleteFromTile() throws {
        let topic = try insertTopic()
        model.startEditing()

        model.startDeparture(of: topic)
        #expect(model.isTopicDeparting)
        #expect(!model.isCardDeparting)

        model.finishDeparture(in: context)
        #expect(model.isEditing)
        #expect(try context.fetchCount(FetchDescriptor<Topic>()) == 0)
    }

    @Test("One topic departs at a time")
    func oneDepartureAtATime() throws {
        let pizza = try insertTopic("Pizza", sortOrder: 0)
        let tacos = try insertTopic("Tacos", sortOrder: 1)

        model.startDeparture(of: pizza)
        model.startDeparture(of: tacos)
        #expect(model.departingTopic == pizza)

        model.finishDeparture(in: context)
        model.finishDeparture(in: context)
        #expect(try context.fetch(FetchDescriptor<Topic>()).map(\.name) == ["Tacos"])
    }

    // MARK: - Helpers

    /// A saved topic, as the Home page's tiles show them.
    private func insertTopic(_ name: String = "Pizza", sortOrder: Int = 0) throws -> Topic {
        let topic = Topic(name: name, emoji: "🍕", sortOrder: sortOrder)
        context.insert(topic)
        try context.save()
        return topic
    }
}
