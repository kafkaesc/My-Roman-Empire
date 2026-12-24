//
//  HowOften.swift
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
nonisolated struct HowOften {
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
        /// A topic was added after the earlier days began, so they would
        /// undercount.
        case notEnoughHistory
        /// How many more thoughts there were, or fewer if negative.
        case thoughts(Int)
        /// The change in percent, rounded.
        case percent(Int)
    }

    /// Below this many thoughts in the earlier days, the change is given in
    /// thoughts, since a percent overstates small changes: 2 to 4 is +100%.
    static let fewThoughts = 20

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
        let firstDay = topics.map(\.firstDay).min()
        bars = periods.map { period in
            let countedDays = firstDay.flatMap { Self.days(of: period, from: $0) }
            return Bar(days: period, values: topics.map { Self.perDay($0, on: countedDays) })
        }
        guard let rangeStart = periods.first?.lowerBound, rangeStart < today, let firstDay else {
            average = nil
            change = .notEnoughHistory
            return
        }
        let finishedDays = rangeStart...today.advanced(by: -1)
        if let countedDays = Self.days(of: finishedDays, from: firstDay) {
            average = topics.reduce(0) { total, topic in total + Self.perDay(topic, on: countedDays) }
        } else {
            average = nil
        }
        change = Self.change(over: finishedDays, for: topics)
    }

    /// The part of `days` from `firstDay` on, or `nil` if it all comes before.
    private static func days(of days: ClosedRange<LocalDay>, from firstDay: LocalDay)
        -> ClosedRange<LocalDay>?
    {
        let start = max(days.lowerBound, firstDay)
        guard start <= days.upperBound else { return nil }
        return start...days.upperBound
    }

    /// The topic's thoughts a day on `days`, or 0 when no days count.
    private static func perDay(_ topic: TopicThoughts, on days: ClosedRange<LocalDay>?) -> Double {
        guard let days else { return 0 }
        return Double(topic.thoughts(on: days)) / Double(days.count)
    }

    private static func change(over days: ClosedRange<LocalDay>, for topics: [TopicThoughts])
        -> Change
    {
        let earlierDays = days.lowerBound.advanced(by: -days.count)...days.lowerBound.advanced(by: -1)
        guard !topics.isEmpty, topics.allSatisfy({ $0.firstDay <= earlierDays.lowerBound }) else {
            return .notEnoughHistory
        }
        let now = topics.reduce(0) { total, topic in total + topic.thoughts(on: days) }
        let earlier = topics.reduce(0) { total, topic in total + topic.thoughts(on: earlierDays) }
        let difference = now - earlier
        if earlier < fewThoughts { return .thoughts(difference) }
        return .percent(Int((Double(difference) / Double(earlier) * 100).rounded()))
    }
}
