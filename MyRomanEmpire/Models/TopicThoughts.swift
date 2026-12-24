//
//  TopicThoughts.swift
//  MyRomanEmpire
//

import Foundation

/// One topic's thoughts, counted by day for Trends.
///
/// Nonisolated, so Trends can do its math off the main actor.
nonisolated struct TopicThoughts {
    /// The day the topic was added, where Trends starts counting its days.
    let firstDay: LocalDay
    private let countsByDay: [LocalDay: Int]

    init(firstDay: LocalDay, records: [ThoughtRecord]) {
        self.firstDay = firstDay
        countsByDay = records.reduce(into: [LocalDay: Int]()) { counts, record in
            counts[record.day, default: 0] += 1
        }
    }

    func thoughts(on days: ClosedRange<LocalDay>) -> Int {
        days.reduce(0) { total, day in total + (countsByDay[day] ?? 0) }
    }
}
