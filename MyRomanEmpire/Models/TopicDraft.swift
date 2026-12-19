//
//  TopicDraft.swift
//  MyRomanEmpire
//

import Foundation
import SwiftData

/// The unsaved name and emoji of a topic while its card is open, either a new
/// topic or one being edited. Nothing changes until `save(in:)`.
struct TopicDraft {
    /// The most characters a name can have.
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

    /// The name as it's saved: without spaces or line breaks around it, and
    /// no longer than `nameLimit`, however it was set.
    var trimmedName: String {
        String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.nameLimit))
    }

    var canSave: Bool {
        !trimmedName.isEmpty && !emoji.isEmpty
    }

    // MARK: - Editing the name

    /// What an edit to the name field was. See `nameEdit(from:to:)`.
    enum NameEdit: Equatable {
        /// Typing, pasting or deleting, which leaves this name: on one line
        /// and within `nameLimit`.
        case text(String)
        /// The Return key, which saves the topic. The name stays as it was.
        case returnKey
    }

    /// Reads an edit the name field made, from `oldName` to `newName`.
    ///
    /// The field wraps to two lines, so it types Return as a line break
    /// instead of submitting. An edit that adds a line break and nothing else
    /// is Return. Other line breaks, such as in pasted text, become spaces, so
    /// pasting can't save the topic or go past `nameLimit`.
    static func nameEdit(from oldName: String, to newName: String) -> NameEdit {
        let isReturnKey = newName.contains(where: \.isNewline) && newName.filter { !$0.isNewline } == oldName
        if isReturnKey { return .returnKey }
        let oneLine = newName.split(whereSeparator: \.isNewline).joined(separator: " ")
        return .text(String(oneLine.prefix(nameLimit)))
    }

    // MARK: - Saving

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
