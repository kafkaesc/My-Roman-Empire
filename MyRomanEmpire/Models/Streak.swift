//
//  Streak.swift
//  MyRomanEmpire
//

import Foundation

/// The numbers behind the Streak card: runs of days with a thought, and a
/// calendar of recent weeks shaded by how busy each day was.
///
/// Days count from when the first topic was added. Nonisolated, so Trends
/// can do its math off the main actor.
nonisolated struct Streak {
    struct CalendarDay: Equatable {
        let day: LocalDay
        /// 0 for no thoughts, then 1 to `topLevel`, where `topLevel` is the
        /// calendar's busiest days. `nil` before the first topic was added and
        /// after today.
        let level: Int?
    }

    static let weekCount = 20
    static let topLevel = 4

    /// Days in a row with a thought, up to today. Today doesn't break the run
    /// until it's over, so while it has no thought the run ends yesterday.
    let current: Int
    /// The longest run of days with a thought.
    let best: Int
    /// The last `weekCount` weeks, oldest first, each from `firstWeekday`. The
    /// last holds today.
    let weeks: [[CalendarDay]]

    init(
        topics: [TopicThoughts], today: LocalDay,
        firstWeekday: Int = Calendar.current.firstWeekday
    ) {
        let countedDays = topics.map(\.firstDay).min().flatMap { firstDay in
            firstDay <= today ? firstDay...today : nil
        }
        let hasThought = { (day: LocalDay) in Self.thoughts(on: day, for: topics) > 0 }

        var current = 0
        if let countedDays {
            var day = hasThought(today) ? today : today.advanced(by: -1)
            while countedDays.contains(day), hasThought(day) {
                current += 1
                day = day.advanced(by: -1)
            }
        }
        self.current = current

        var best = 0
        var run = 0
        if let countedDays {
            for day in countedDays {
                run = hasThought(day) ? run + 1 : 0
                best = max(best, run)
            }
        }
        self.best = best

        let firstShown = today.startOfWeek(firstWeekday: firstWeekday)
            .advanced(by: -7 * (Self.weekCount - 1))
        let shownDays = firstShown...firstShown.advanced(by: 7 * Self.weekCount - 1)
        let busiest =
            shownDays.filter { countedDays?.contains($0) ?? false }
            .map { Self.thoughts(on: $0, for: topics) }
            .max() ?? 0
        weeks = stride(from: 0, to: shownDays.count, by: 7).map { offset in
            (0..<7).map { index in
                let day = firstShown.advanced(by: offset + index)
                guard countedDays?.contains(day) ?? false else {
                    return CalendarDay(day: day, level: nil)
                }
                let count = Self.thoughts(on: day, for: topics)
                return CalendarDay(day: day, level: Self.level(of: count, busiest: busiest))
            }
        }
    }

    private static func thoughts(on day: LocalDay, for topics: [TopicThoughts]) -> Int {
        topics.reduce(0) { total, topic in total + topic.thoughts(on: day...day) }
    }

    /// How busy `count` is next to `busiest`, rounded up to a level, so a
    /// single thought still shows.
    private static func level(of count: Int, busiest: Int) -> Int {
        guard count > 0 else { return 0 }
        return min(topLevel, (topLevel * count + busiest - 1) / busiest)
    }
}
