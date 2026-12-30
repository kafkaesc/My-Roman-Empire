//
//  Topic.swift
//  MyRomanEmpire
//

import Foundation
import SwiftData

/// Something the user thinks about all the time, with a name and an emoji.
@Model
final class Topic {
    /// The most topics a user can track at once.
    static let maxCount = 4

    var name: String
    var emoji: String
    var sortOrder: Int
    var createdAt: Date
    /// `color`'s raw value. `nil` for topics saved before there were colors,
    /// until `TopicStore` gives them one.
    private var colorSlot: Int?

    @Relationship(deleteRule: .cascade, inverse: \ThoughtEvent.topic)
    var events: [ThoughtEvent] = []

    init(
        name: String, emoji: String, sortOrder: Int, color: TopicColor? = nil,
        createdAt: Date = .now
    ) {
        self.name = name
        self.emoji = emoji
        self.sortOrder = sortOrder
        self.colorSlot = color?.rawValue
        self.createdAt = createdAt
    }

    /// The topic's color in Trends, or `nil` until `TopicStore` gives it one.
    var color: TopicColor? {
        get { colorSlot.flatMap(TopicColor.init(rawValue:)) }
        set { colorSlot = newValue?.rawValue }
    }

    var thoughtCount: Int { events.count }
}
