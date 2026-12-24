//
//  SampleHistory.swift
//  MyRomanEmpire
//

#if DEBUG
import Foundation

/// About a year of made-up thoughts for previews and tests, shaped like real
/// use: each topic has its own rhythm through the day and week, one was added
/// a few months ago, a week was spent in another time zone, and a few days
/// were missed.
///
/// Seeded, so the same end date and time zone give the same history.
struct SampleHistory {
    struct SampleTopic {
        let name: String
        let emoji: String
        let createdAt: Date
    }

    struct Thought {
        /// The thought's topic, as an index into `topics`.
        let topicIndex: Int
        let timestamp: Date
        let timeZone: TimeZone
    }

    let topics: [SampleTopic]
    /// Oldest first.
    let thoughts: [Thought]

    /// Days with no thoughts at all, counting back from the end date's day.
    private static let missedDays = 20...22
    /// The week spent away, counting back as above.
    private static let tripDays = 50...56

    private static let rhythms = [
        Rhythm(
            name: "The Roman Empire", emoji: "🏛️", createdDaysAgo: 400, dailyRate: 2.2,
            weekdayFactors: [1.5, 0.85, 0.9, 0.9, 0.95, 1, 1.2],
            startFactor: 0.8, endFactor: 1.2, awayFactor: 2.5,
            hourWeights: [
                0.3, 0.15, 0.05, 0.02, 0.02, 0.05, 0.3, 0.8, 1, 0.8, 0.7, 0.8,
                1.3, 1.1, 0.7, 0.6, 0.7, 0.9, 1, 1.2, 1.8, 2.6, 2.8, 1.4,
            ]
        ),
        Rhythm(
            name: "Pizza", emoji: "🍕", createdDaysAgo: 345, dailyRate: 1,
            weekdayFactors: [0.9, 0.7, 0.75, 0.8, 0.9, 1.7, 1.4],
            startFactor: 1, endFactor: 1, awayFactor: 1.8,
            hourWeights: [
                0.1, 0.05, 0.02, 0.01, 0.01, 0.02, 0.05, 0.15, 0.2, 0.3, 0.6, 1.6,
                2.4, 1.6, 0.6, 0.4, 0.6, 1.4, 2.2, 2, 1, 0.6, 0.5, 0.3,
            ]
        ),
        Rhythm(
            name: "Kimchi", emoji: "🐶", createdDaysAgo: 110, dailyRate: 3,
            weekdayFactors: [1.2, 0.95, 0.95, 0.95, 0.95, 0.95, 1.2],
            startFactor: 1.4, endFactor: 1, awayFactor: 1.3,
            hourWeights: [
                0.1, 0.05, 0.03, 0.03, 0.05, 0.4, 1.6, 2.6, 1.4, 0.6, 0.5, 0.6,
                0.9, 0.7, 0.5, 0.6, 0.8, 1.8, 2.4, 1.3, 0.9, 1, 1.2, 0.4,
            ]
        ),
    ]

    /// A history up to `end`, lived in `homeZone` apart from the trip.
    init(endingAt end: Date = .now, timeZone homeZone: TimeZone = .current, seed: UInt64 = 2026) {
        var generator = SeededGenerator(state: seed)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = homeZone
        let lastDay = calendar.startOfDay(for: end)
        func day(_ daysAgo: Int) -> Date {
            calendar.date(byAdding: .day, value: -daysAgo, to: lastDay) ?? lastDay
        }
        let tripZone = Self.tripZone(awayFrom: homeZone, at: end)

        topics = Self.rhythms.map {
            SampleTopic(name: $0.name, emoji: $0.emoji, createdAt: day($0.createdDaysAgo))
        }

        var thoughts: [Thought] = []
        let firstDay = Self.rhythms.map(\.createdDaysAgo).max() ?? 0
        for daysAgo in stride(from: firstDay, through: 0, by: -1)
        where !Self.missedDays.contains(daysAgo) {
            let isAway = Self.tripDays.contains(daysAgo)
            // Abroad, the hours are on the trip's clock, as the user saw them.
            var zoneCalendar = calendar
            zoneCalendar.timeZone = isAway ? tripZone : homeZone
            let date = day(daysAgo)
            let weekday = calendar.component(.weekday, from: date)
            var parts = calendar.dateComponents([.year, .month, .day], from: date)
            for (index, rhythm) in Self.rhythms.enumerated() where daysAgo <= rhythm.createdDaysAgo
            {
                let mean = rhythm.rate(daysAgo: daysAgo, weekday: weekday, isAway: isAway)
                for _ in 0..<Self.poisson(mean: mean, using: &generator) {
                    parts.hour = Self.pick(from: rhythm.hourWeights, using: &generator)
                    parts.minute = Int.random(in: 0..<60, using: &generator)
                    guard let timestamp = zoneCalendar.date(from: parts), timestamp <= end else {
                        continue
                    }
                    thoughts.append(
                        Thought(
                            topicIndex: index, timestamp: timestamp,
                            timeZone: zoneCalendar.timeZone))
                }
            }
        }
        self.thoughts = thoughts.sorted { $0.timestamp < $1.timestamp }
    }

    /// Rome, or Tokyo if home already keeps Rome's time, so the trip always
    /// crosses time zones.
    private static func tripZone(awayFrom home: TimeZone, at date: Date) -> TimeZone {
        let rome = TimeZone(identifier: "Europe/Rome") ?? .gmt
        if rome.secondsFromGMT(for: date) != home.secondsFromGMT(for: date) { return rome }
        return TimeZone(identifier: "Asia/Tokyo") ?? .gmt
    }

    /// A random count for a day averaging `mean`, by Knuth's method.
    private static func poisson(mean: Double, using generator: inout SeededGenerator) -> Int {
        let limit = exp(-mean)
        var count = 0
        var product = Double.random(in: 0..<1, using: &generator)
        while product > limit {
            count += 1
            product *= Double.random(in: 0..<1, using: &generator)
        }
        return count
    }

    /// A random index into `weights`, each as likely as its weight.
    private static func pick(from weights: [Double], using generator: inout SeededGenerator) -> Int
    {
        var remaining = Double.random(in: 0..<weights.reduce(0, +), using: &generator)
        for (index, weight) in weights.enumerated() {
            if remaining < weight { return index }
            remaining -= weight
        }
        return weights.count - 1
    }
}

/// How often a sample topic comes to mind.
private struct Rhythm {
    let name: String
    let emoji: String
    let createdDaysAgo: Int
    /// Thoughts on a typical day.
    let dailyRate: Double
    /// Each weekday against a typical day, Sunday first, as `Calendar`
    /// numbers them.
    let weekdayFactors: [Double]
    /// The rate against a typical day when the topic was added, and now. It
    /// moves evenly from one to the other.
    let startFactor: Double
    let endFactor: Double
    /// The rate against a typical day on the trip.
    let awayFactor: Double
    /// How likely each hour of the day is, midnight first.
    let hourWeights: [Double]

    func rate(daysAgo: Int, weekday: Int, isAway: Bool) -> Double {
        let progress = 1 - Double(daysAgo) / Double(max(createdDaysAgo, 1))
        let trend = startFactor + (endFactor - startFactor) * progress
        return dailyRate * weekdayFactors[weekday - 1] * trend * (isAway ? awayFactor : 1)
    }
}

/// SplitMix64: a small, fast generator that repeats its sequence for a seed,
/// unlike the system's.
private struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var mixed = state
        mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
        return mixed ^ (mixed >> 31)
    }
}
#endif
