//
//  ThoughtFrequency.swift
//  MyRomanEmpire
//

import Foundation

/// The numbers behind the How often card: each bar's thoughts, the average,
/// and the change from the days before.
///
/// Days count only from when the first of the topics was added, so a new
/// topic isn't watered down by days before it existed, and the average line
/// matches the bars.
///
/// Nonisolated, so Trends can do its math off the main actor.
nonisolated struct ThoughtFrequency {
    struct Bar {
        let days: ClosedRange<LocalDay>
        /// Each topic's thoughts a day, in the order the topics were given,
        /// which for a one-day bar is its count. Today counts so far, so a
        /// thought shows up as soon as it's logged.
        let values: [Double]
    }

    /// How the range's finished days compare with the same number of days
    /// just before them.
    enum Change: Equatable {
        /// There's nothing fair to compare with: there are no topics, or one
        /// was added after the earlier days began, so they would undercount.
        case notEnoughHistory
        /// How many more thoughts there were, or fewer if negative.
        case thoughts(Int)
        /// The change in percent, rounded.
        case percent(Int)
    }

    /// Below this many thoughts in the earlier days, the change is given in
    /// thoughts, since a percent overstates small changes: 2 to 4 is +100%.
    static let minimumThoughtsForPercent = 20

    let bars: [Bar]
    /// Thoughts a day over the range's finished days, for all the topics
    /// together. `nil` until a topic has a finished day.
    let average: Double?
    let change: Change

    /// The numbers for `topics`, stacked in the order given. Today is left
    /// out of the average and the change, since it isn't over yet.
    init(
        range: TrendRange, topics: [TopicThoughts], today: LocalDay,
        firstWeekday: Int = Calendar.current.firstWeekday
    ) {
        let periods = range.periods(endingOn: today, firstWeekday: firstWeekday)
        bars = periods.map { period in
            let countedDays = topics.countedDays(in: period)
            return Bar(days: period, values: topics.map { Self.perDay($0, on: countedDays) })
        }
        guard let rangeStart = periods.first?.lowerBound, rangeStart < today else {
            average = nil
            change = .notEnoughHistory
            return
        }
        let finishedDays = rangeStart...today.advanced(by: -1)
        average = topics.countedDays(in: finishedDays).map { countedDays in
            Double(topics.thoughts(on: countedDays)) / Double(countedDays.count)
        }
        change = Self.change(over: finishedDays, for: topics)
    }

    /// The topic's thoughts a day on `days`, or 0 when no days count.
    private static func perDay(_ topic: TopicThoughts, on days: ClosedRange<LocalDay>?) -> Double {
        guard let days else { return 0 }
        return Double(topic.thoughts(on: days)) / Double(days.count)
    }

    private static func change(over days: ClosedRange<LocalDay>, for topics: [TopicThoughts])
        -> Change
    {
        let earlierDays = days.previous
        guard !topics.isEmpty, topics.allSatisfy({ $0.firstDay <= earlierDays.lowerBound }) else {
            return .notEnoughHistory
        }
        let earlier = topics.thoughts(on: earlierDays)
        let difference = topics.thoughts(on: days) - earlier
        // Checked apart from `minimumThoughtsForPercent` so that it can't divide by zero
        guard earlier >= minimumThoughtsForPercent, earlier > 0 else {
            return .thoughts(difference)
        }
        return .percent(Int((Double(difference) / Double(earlier) * 100).rounded()))
    }
}
