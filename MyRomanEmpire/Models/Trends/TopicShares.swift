//
//  TopicShares.swift
//  MyRomanEmpire
//

import Foundation

/// The numbers behind the Share card: each topic's part of the thoughts over
/// `ClosedRange.recentDays(before:)`.
///
/// Nonisolated, so Trends can do its math off the main actor.
nonisolated struct TopicShares {
    /// With fewer thoughts than this, percents would swing on every tap, so
    /// there are none yet.
    static let minimumThoughts = 10

    /// Each topic's thoughts, in the order given.
    let thoughts: [Int]
    /// Each topic's percent of the thoughts, adding up to exactly 100. `nil`
    /// without enough to go on.
    let percents: [Int]?

    init(topics: [TopicThoughts], today: LocalDay) {
        let recentDays = ClosedRange.recentDays(before: today)
        thoughts = topics.map { $0.thoughts(on: recentDays) }
        let total = thoughts.reduce(0, +)
        percents = total >= Self.minimumThoughts ? Self.percents(of: thoughts, total: total) : nil
    }

    /// Whole percents that add up to 100: each is rounded down, then the
    /// points left over go to those that lost the most in rounding, the
    /// earliest on a tie.
    private static func percents(of counts: [Int], total: Int) -> [Int] {
        var percents = counts.map { $0 * 100 / total }
        let remainders = counts.map { $0 * 100 % total }
        let byRemainder = counts.indices.sorted { first, second in
            if remainders[first] != remainders[second] {
                return remainders[first] > remainders[second]
            }
            return first < second
        }
        for index in byRemainder.prefix(100 - percents.reduce(0, +)) {
            percents[index] += 1
        }
        return percents
    }
}
