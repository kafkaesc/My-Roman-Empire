//
//  TopicLineup.swift
//  MyRomanEmpire
//

import Foundation
import SwiftData

/// The Trends page's topics in order, and which of them the cards show: all
/// of them, or the one picked in the filter.
///
/// The cards' math takes only the shown topics' thoughts, and returns a value
/// for each, in the same order. `value(of:in:)` matches those values back to
/// the topics in this one place, so a topic's color can't land on another
/// topic's bar. Every topic stays a member when one is picked, so a chart can
/// shrink the others' bars to nothing instead of removing them.
nonisolated struct TopicLineup {
    /// What a card needs to draw and label a topic.
    struct Member: Identifiable {
        let id: PersistentIdentifier
        let name: String
        let emoji: String
        let color: TopicColor?
        let thoughts: TopicThoughts
    }

    /// Every topic, in the page's order.
    let members: [Member]
    /// The topics the cards show, in the page's order.
    let shown: [Member]

    /// `picked` is one of `topics`, or `nil` for all of them.
    @MainActor
    init(topics: [Topic], picked: Topic?, in timeZone: TimeZone = .current) {
        let members = topics.map { Member($0, in: timeZone) }
        self.members = members
        guard let pickedID = picked?.persistentModelID else {
            shown = members
            return
        }
        shown = members.filter { $0.id == pickedID }
    }

    /// The shown topics' thoughts, in order, for the cards' math.
    var shownThoughts: [TopicThoughts] { shown.map(\.thoughts) }

    /// `member`'s value in `values`, which the cards' math returns for
    /// `shownThoughts`, or `nil` when it's filtered out.
    func value<Value>(of member: Member, in values: [Value]) -> Value? {
        guard let index = shown.firstIndex(where: { $0.id == member.id }),
            values.indices.contains(index)
        else { return nil }
        return values[index]
    }
}

extension TopicLineup.Member {
    @MainActor
    init(_ topic: Topic, in timeZone: TimeZone) {
        id = topic.persistentModelID
        name = topic.name
        emoji = topic.emoji
        color = topic.color
        thoughts = TopicThoughts(topic, in: timeZone)
    }
}
