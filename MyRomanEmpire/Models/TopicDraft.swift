//
//  TopicDraft.swift
//  MyRomanEmpire
//

import Foundation
import SwiftData

/// The unsaved name and emoji of a topic while its card is open, either a new
/// topic or one being edited. Nothing changes until `save(in:)`.
struct TopicDraft {
    static let nameLimit = 16
    static let defaultEmoji = "🏛️"

    /// The topic being edited, or `nil` when creating a new one.
    let topic: Topic?
    var name: String
    var emoji: String

    init(editing topic: Topic? = nil) {
        self.topic = topic
        name = topic?.name ?? ""
        emoji = topic?.emoji ?? Self.defaultEmoji
    }

    var isNew: Bool { topic == nil }

    var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var canSave: Bool {
        !trimmedName.isEmpty && !emoji.isEmpty
    }

    /// Updates the topic being edited, or adds a new topic after the others
    /// unless the limit has been reached. Does nothing if it can't be saved.
    func save(in context: ModelContext) throws {
        guard canSave else { return }
        if let topic {
            topic.name = trimmedName
            topic.emoji = emoji
        } else {
            guard try context.fetchCount(FetchDescriptor<Topic>()) < Topic.maxCount else { return }
            var last = FetchDescriptor<Topic>(sortBy: [SortDescriptor(\.sortOrder, order: .reverse)])
            last.fetchLimit = 1
            let nextOrder = (try context.fetch(last).first?.sortOrder ?? -1) + 1
            context.insert(Topic(name: trimmedName, emoji: emoji, sortOrder: nextOrder))
        }
        try context.save()
    }
}
