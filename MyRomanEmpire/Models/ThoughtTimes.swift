//
//  ThoughtTimes.swift
//  MyRomanEmpire
//

import Foundation

/// The numbers behind the When card: the hours and weekdays thoughts come
/// at, over `TrendRange.recentDays(before:)`.
///
/// Nonisolated, so Trends can do its math off the main actor.
nonisolated struct ThoughtTimes {
    /// With fewer thoughts or days than these, the busiest hours and weekday
    /// would be noise, so there are none yet.
    static let minimumThoughts = 20
    static let minimumDays = 14

    /// Each hour's thoughts, midnight first, as a count for each topic in the
    /// order given.
    let byHour: [[Int]]
    /// Each weekday's thoughts a day, Sunday first as `LocalDay.weekday`
    /// numbers them, for each topic. Days count from when the first topic
    /// was added.
    let byWeekday: [[Double]]
    /// The first of the two hours in a row with the most thoughts, which may
    /// run past midnight. `nil` without enough to go on.
    let peakHour: Int?
    /// The weekday with the most thoughts a day, numbered as in
    /// `LocalDay.weekday`. `nil` without enough to go on.
    let busiestWeekday: Int?

    init(topics: [TopicThoughts], today: LocalDay) {
        let countedDays = topics.map(\.firstDay).min().flatMap {
            TrendRange.recentDays(before: today).starting(from: $0)
        }
        let hourCounts = topics.map { topic in
            countedDays.map { topic.thoughtsByHour(on: $0) } ?? Array(repeating: 0, count: 24)
        }
        byHour = (0..<24).map { hour in hourCounts.map { $0[hour] } }

        var weekdayCounts = Array(repeating: Array(repeating: 0, count: topics.count), count: 7)
        var weekdayDays = Array(repeating: 0, count: 7)
        if let countedDays {
            for day in countedDays {
                weekdayDays[day.weekday - 1] += 1
                for (index, topic) in topics.enumerated() {
                    weekdayCounts[day.weekday - 1][index] += topic.thoughts(on: day...day)
                }
            }
        }
        byWeekday = zip(weekdayCounts, weekdayDays).map { counts, days in
            counts.map { days == 0 ? 0 : Double($0) / Double(days) }
        }

        let hourTotals = byHour.map { $0.reduce(0, +) }
        guard let countedDays, countedDays.count >= Self.minimumDays,
            hourTotals.reduce(0, +) >= Self.minimumThoughts
        else {
            peakHour = nil
            busiestWeekday = nil
            return
        }
        peakHour = Self.indexOfMost((0..<24).map { hourTotals[$0] + hourTotals[($0 + 1) % 24] })
        busiestWeekday = Self.indexOfMost(byWeekday.map { $0.reduce(0, +) }).map { $0 + 1 }
    }

    /// The index of the largest value, the earliest on a tie.
    private static func indexOfMost<Value: Comparable>(_ values: [Value]) -> Int? {
        guard !values.isEmpty else { return nil }
        return values.indices.reduce(0) { best, index in
            values[index] > values[best] ? index : best
        }
    }
}
