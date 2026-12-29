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
        // Each day's thoughts, from the first topic's day through today. None
        // if that day hasn't come yet.
        let days = topics.firstDay.map { Array(stride(from: $0, through: today, by: 1)) } ?? []
        let counts = days.map { topics.thoughts(on: $0...$0) }
        current = Self.currentRun(in: counts)
        // The longest stretch between days without a thought.
        best = counts.split { $0 == 0 }.map(\.count).max() ?? 0
        weeks = Self.weeks(
            endingOn: today, firstWeekday: firstWeekday,
            counts: Dictionary(uniqueKeysWithValues: zip(days, counts)))
    }

    /// The days in a row with a thought at the end of `counts`, which ends
    /// with today.
    private static func currentRun(in counts: [Int]) -> Int {
        // Today doesn't break the run until it's over.
        let hasThoughtToday = (counts.last ?? 0) > 0
        return counts.dropLast(hasThoughtToday ? 0 : 1).reversed().prefix { $0 > 0 }.count
    }

    /// The calendar for `weeks`, shading each day by its count in `counts`.
    /// Days missing from `counts` aren't counted, so they have no level.
    private static func weeks(
        endingOn today: LocalDay, firstWeekday: Int, counts: [LocalDay: Int]
    ) -> [[CalendarDay]] {
        let firstShown = today.startOfWeek(firstWeekday: firstWeekday)
            .advanced(by: -7 * (weekCount - 1))
        let shownDays = firstShown...firstShown.advanced(by: 7 * weekCount - 1)
        let busiest = shownDays.compactMap { counts[$0] }.max() ?? 0
        return (0..<weekCount).map { week in
            let weekStart = firstShown.advanced(by: 7 * week)
            return (0..<7).map { offset in
                let day = weekStart.advanced(by: offset)
                let count = counts[day]
                return CalendarDay(day: day, level: count.map { level(of: $0, busiest: busiest) })
            }
        }
    }

    /// How busy `count` is next to `busiest`, rounded up to a level, so a
    /// single thought still shows.
    private static func level(of count: Int, busiest: Int) -> Int {
        guard count > 0 else { return 0 }
        return min(topLevel, (topLevel * count + busiest - 1) / busiest)
    }
}
