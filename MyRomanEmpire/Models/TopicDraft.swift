//
//  TopicDraft.swift
//  MyRomanEmpire
//

import Foundation

/// The unsaved name and emoji of a topic while its card is open, either a new
/// topic or one being edited. Nothing changes until `TopicStore` saves it.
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

    /// The name as it's saved: trimmed of spaces and line breaks, and cut to
    /// `nameLimit`.
    var trimmedName: String {
        String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.nameLimit))
    }

    var canSave: Bool {
        !trimmedName.isEmpty && !emoji.isEmpty
    }

    // MARK: - Editing the name

    /// What an edit to the name field was. See `nameEdit(from:to:)`.
    enum NameEdit: Equatable {
        /// Typing, pasting or deleting, with the name it leaves, kept on one
        /// line and within `nameLimit`.
        case text(String)
        /// The Return key, which saves the topic. The name stays as it was.
        case returnKey
    }

    /// Reads an edit the name field made, from `oldName` to `newName`.
    ///
    /// The field wraps to two lines, so Return types a line break instead of
    /// submitting. An edit that only adds a line break is Return. Other line
    /// breaks, as in pasted text, become spaces, so a paste never saves.
    static func nameEdit(from oldName: String, to newName: String) -> NameEdit {
        let isReturnKey =
            newName.contains(where: \.isNewline) && newName.filter { !$0.isNewline } == oldName
        if isReturnKey { return .returnKey }
        let oneLine = newName.split(whereSeparator: \.isNewline).joined(separator: " ")
        return .text(String(oneLine.prefix(nameLimit)))
    }
}
