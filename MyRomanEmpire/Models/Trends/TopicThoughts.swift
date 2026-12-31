//
//  TopicThoughts.swift
//  MyRomanEmpire
//

import Foundation

/// One topic's thoughts, counted by day and hour for Trends.
///
/// Nonisolated, so Trends can do its math off the main actor.
nonisolated struct TopicThoughts {
    /// The day Trends starts counting the topic's days: the day it was added,
    /// or its first thought's day if that's earlier.
    let firstDay: LocalDay
    private let countsByDay: [LocalDay: Int]
    /// Each day's thoughts in each hour, midnight first.
    private let hourCountsByDay: [LocalDay: [Int]]

    init(firstDay: LocalDay, records: [ThoughtRecord]) {
        // A thought's day comes from the offset it was logged at, so it can
        // come before the topic's day when that's read in a time zone ahead.
        self.firstDay = min(firstDay, records.map(\.day).min() ?? firstDay)
        var countsByDay: [LocalDay: Int] = [:]
        var hourCountsByDay: [LocalDay: [Int]] = [:]
        for record in records {
            countsByDay[record.day, default: 0] += 1
            hourCountsByDay[record.day, default: Array(repeating: 0, count: 24)][record.hour] += 1
        }
        self.countsByDay = countsByDay
        self.hourCountsByDay = hourCountsByDay
    }

    /// `topic`'s thoughts. Its first day is the day it was added on the clock
    /// in `timeZone`, since a topic doesn't save the UTC offset it was added
    /// at.
    @MainActor
    init(_ topic: Topic, in timeZone: TimeZone = .current) {
        self.init(
            firstDay: LocalDay(topic.createdAt, in: timeZone),
            records: topic.events.map { ThoughtRecord($0) })
    }

    func thoughts(on days: ClosedRange<LocalDay>) -> Int {
        days.reduce(0) { total, day in total + (countsByDay[day] ?? 0) }
    }

    /// The thoughts in each hour of the day over `days`, midnight first.
    func thoughtsByHour(on days: ClosedRange<LocalDay>) -> [Int] {
        days.reduce(into: Array(repeating: 0, count: 24)) { totals, day in
            guard let hours = hourCountsByDay[day] else { return }
            for hour in hours.indices {
                totals[hour] += hours[hour]
            }
        }
    }
}
