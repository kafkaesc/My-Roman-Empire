//
//  Topic.swift
//  MyRomanEmpire
//

import Foundation
import SwiftData

/// Something the user thinks about all the time a name and an
/// associated emoji. The count is derived from the logged events.
@Model
final class Topic {
    /// The most topics a user can track at once.
    static let maxCount = 4

    var name: String
    var emoji: String
    var sortOrder: Int
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \ThoughtEvent.topic)
    var events: [ThoughtEvent] = []

    init(name: String, emoji: String, sortOrder: Int, createdAt: Date = .now) {
        self.name = name
        self.emoji = emoji
        self.sortOrder = sortOrder
        self.createdAt = createdAt
    }

    var thoughtCount: Int { events.count }
}
