//
//  HomeModel.swift
//  MyRomanEmpire
//

import Foundation
import Observation
import SwiftData

/// The Home page's editing state: edit mode, the topic card, and a topic
/// being deleted, with the steps that change them. Each step acts only from
/// the states it makes sense in, so a late or repeated tap can't leave the
/// page half open or half closed.
///
/// It decides what changes, and `HomePage` decides how each change animates.
/// Kept apart so the rules can be tested without drawing anything.
@Observable
final class HomeModel {
    /// The topic card. Only one is open at a time.
    enum Card {
        case closed
        /// A new or existing topic's card, with the emoji picker over it
        /// while `isChoosingEmoji`.
        case open(TopicDraft, isChoosingEmoji: Bool)
        /// A discarded new card shrinking back into the Add Topic button.
        case shrinking(TopicDraft)
    }

    private(set) var card = Card.closed
    /// Edit mode, entered by long-pressing any tile: every tile shows delete
    /// and edit buttons.
    private(set) var isEditing = false
    /// A topic being deleted. Its tile, or its open card, slides away while
    /// keeping its spot, and the topic is deleted once it's gone.
    private(set) var departingTopic: Topic?
    /// Shared by the Add Topic button's background and a new card's, so one
    /// grows into the other. Replaced when a new topic is saved, so the saved
    /// card becomes a tile instead of shrinking back into the button.
    private(set) var addButtonMorphID = UUID()
    /// The topic the delete alert asks about while it's set.
    var topicPendingDeletion: Topic?
    var saveFailure: SaveFailure?

    // MARK: - Reading the card

    /// The card's topic, including while a discarded card shrinks away.
    var draft: TopicDraft? {
        switch card {
        case .closed: nil
        case .open(let draft, _), .shrinking(let draft): draft
        }
    }

    /// Whether a card shows, including while a discarded one shrinks away.
    var isCardOpen: Bool { draft != nil }

    var isChoosingEmoji: Bool {
        if case .open(_, isChoosingEmoji: true) = card { return true }
        return false
    }

    var isCardShrinking: Bool {
        if case .shrinking = card { return true }
        return false
    }

    var isTopicDeparting: Bool { departingTopic != nil }

    /// Whether the departing topic is the open card's, rather than a tile's.
    var isCardDeparting: Bool { isTopicDeparting && draft?.topic == departingTopic }

    // MARK: - Edit mode

    func startEditing() {
        isEditing = true
    }

    func endEditing() {
        isEditing = false
    }

    /// The Done button: closes any card and ends edit mode.
    func done() {
        card = .closed
        isEditing = false
    }

    /// Ends edit mode, unless a card is open. Switching apps briefly keeps
    /// an open card, and the edit mode it's part of, so what was typed isn't
    /// lost.
    func enterBackground() {
        if !isCardOpen { isEditing = false }
    }

    /// Tapping outside an existing topic's card throws away its changes, and
    /// with no card open, ends edit mode. A new topic's card stays open, so a
    /// stray tap doesn't lose a typed name.
    func tapOutside() {
        switch card {
        case .closed:
            isEditing = false
        case .open(let draft, _) where !draft.isNew:
            card = .closed
        case .open, .shrinking:
            break
        }
    }

    // MARK: - The card

    func openNewCard() {
        guard case .closed = card else { return }
        card = .open(TopicDraft(), isChoosingEmoji: false)
    }

    func openCard(for topic: Topic) {
        guard case .closed = card else { return }
        card = .open(TopicDraft(editing: topic), isChoosingEmoji: false)
    }

    /// Takes the card's edits while it's open. Once it starts to close, a
    /// late edit, such as from its closing animation, can't bring it back.
    func update(_ draft: TopicDraft) {
        guard case .open(_, let isChoosingEmoji) = card else { return }
        card = .open(draft, isChoosingEmoji: isChoosingEmoji)
    }

    func chooseEmoji() {
        guard case .open(let draft, isChoosingEmoji: false) = card else { return }
        card = .open(draft, isChoosingEmoji: true)
    }

    func selectEmoji(_ emoji: String) {
        guard case .open(var draft, isChoosingEmoji: true) = card else { return }
        draft.emoji = emoji
        card = .open(draft, isChoosingEmoji: false)
    }

    func dismissEmojiPicker() {
        guard case .open(let draft, isChoosingEmoji: true) = card else { return }
        card = .open(draft, isChoosingEmoji: false)
    }

    /// Saves the card's topic and closes the card. If it can't be saved, the
    /// card stays open, with its changes, and the error is thrown.
    func saveCard(in context: ModelContext) throws {
        guard case .open(let draft, _) = card, draft.canSave else { return }
        try TopicStore(context: context).save(draft)
        card = .closed
        if draft.isNew { addButtonMorphID = UUID() }
    }

    /// Closes the card without saving it.
    func closeCard() {
        card = .closed
    }

    /// Starts a discarded new card shrinking back into the Add Topic button.
    /// Only a new topic's card shrinks.
    func startShrinkingCard() {
        guard case .open(let draft, _) = card, draft.isNew else { return }
        card = .shrinking(draft)
    }

    /// Closes a card once it has shrunk into the Add Topic button.
    func finishShrinkingCard() {
        guard isCardShrinking else { return }
        card = .closed
    }

    // MARK: - Deleting

    /// Starts `topic`'s tile, or its open card, sliding away. One topic
    /// departs at a time.
    func startDeparture(of topic: Topic) {
        guard departingTopic == nil else { return }
        departingTopic = topic
    }

    /// Deletes the departed topic, closing its card if it's open. If it
    /// can't be deleted, it comes back, and `saveFailure` says so.
    func finishDeparture(in context: ModelContext) {
        guard let topic = departingTopic else { return }
        let topicName = topic.name
        do {
            try TopicStore(context: context).delete(topic)
            if draft?.topic == topic { card = .closed }
        } catch {
            saveFailure = .deletion(topicName: topicName)
        }
        departingTopic = nil
    }
}
