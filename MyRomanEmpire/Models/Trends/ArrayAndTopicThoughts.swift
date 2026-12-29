//
//  ArrayAndTopicThoughts.swift
//  MyRomanEmpire
//

import Foundation

/// Topics shown together, as in the All view, count their days from when the
/// first of them was added.
extension Array where Element == TopicThoughts {
    /// The earliest of the topics' first days, or `nil` without topics.
    nonisolated var firstDay: LocalDay? {
        map(\.firstDay).min()
    }

    /// The part of `days` the topics count, from their first day on, or `nil`
    /// if they count none of it.
    nonisolated func countedDays(in days: ClosedRange<LocalDay>) -> ClosedRange<LocalDay>? {
        firstDay.flatMap { days.starting(from: $0) }
    }

    /// All the topics' thoughts on `days`.
    nonisolated func thoughts(on days: ClosedRange<LocalDay>) -> Int {
        reduce(0) { total, topic in total + topic.thoughts(on: days) }
    }
}
