//
//  ThoughtFrequencyTests.swift
//  MyRomanEmpireTests
//

import Foundation
import Testing

@testable import MyRomanEmpire

/// Today is Wednesday, December 16, 2026 throughout, so W's finished days are
/// Dec 10–15 and the earlier days it compares with are Dec 4–9.
struct ThoughtFrequencyTests {
    // MARK: - Bars

    @Test("W bars hold each day's count for each topic")
    func dailyBars() throws {
        let first = try topic(
            addedOn: "2026-12-01", thoughts: ["2026-12-10": 2, "2026-12-12": 1, "2026-12-16": 3])
        let second = try topic(addedOn: "2026-12-01", thoughts: ["2026-12-12": 4])

        let frequency = ThoughtFrequency(range: .week, topics: [first, second], today: try today())

        // Dec 10 to 16, each with both topics' counts.
        let expected: [[Double]] = [[2, 0], [0, 0], [1, 4], [0, 0], [0, 0], [0, 0], [3, 0]]
        #expect(frequency.bars.map(\.values) == expected)
    }

    @Test("6M bars hold thoughts a day, with this week so far")
    func weeklyBars() throws {
        let topic = try topic(
            addedOn: "2026-06-01",
            thoughts: ["2026-12-06": 14, "2026-12-13": 1, "2026-12-16": 3])

        let bars = ThoughtFrequency(
            range: .sixMonths, topics: [topic], today: try today(), firstWeekday: 1
        ).bars

        #expect(bars.dropLast().last?.values == [2])  // Dec 6–12: 14 thoughts in 7 days
        #expect(bars.last?.values == [1])  // Dec 13–16: 4 thoughts in 4 days, today too
    }

    @Test(
        "Bars count a topic's days only from when it was added",
        arguments: [TrendRange.sixMonths, .year]
    )
    func barsFromFirstDay(range: TrendRange) throws {
        let topic = try topic(addedOn: "2026-12-15", thoughts: ["2026-12-15": 2, "2026-12-16": 4])

        let bars = ThoughtFrequency(
            range: range, topics: [topic], today: try today(), firstWeekday: 1
        ).bars

        #expect(bars.last?.values == [3])  // 6 thoughts on Dec 15 and 16
        #expect(bars.dropLast().allSatisfy { $0.values == [0] })
    }

    @Test("Stacked topics share a bar's days, from when the first was added")
    func stackedBarsShareDays() throws {
        let older = try topic(addedOn: "2026-06-01", thoughts: ["2026-12-13": 4])
        let newer = try topic(addedOn: "2026-12-15", thoughts: ["2026-12-15": 2, "2026-12-16": 4])

        let bars = ThoughtFrequency(
            range: .sixMonths, topics: [older, newer], today: try today(), firstWeekday: 1
        ).bars

        // Dec 13–16 counts all 4 days for both, so the bar is the pair's
        // thoughts a day.
        #expect(bars.last?.values == [1, 1.5])
    }

    // MARK: - Average

    @Test("The average leaves out today")
    func averageLeavesOutToday() throws {
        let topic = try topic(
            addedOn: "2026-12-01",
            thoughts: [
                "2026-12-10": 2, "2026-12-11": 2, "2026-12-12": 2, "2026-12-13": 2, "2026-12-14": 2,
                "2026-12-15": 2, "2026-12-16": 10,
            ])

        let frequency = ThoughtFrequency(range: .week, topics: [topic], today: try today())

        #expect(frequency.average == 2)
        #expect(frequency.bars.last?.values == [10])
    }

    @Test("The average counts days from when the first topic was added")
    func averageFromFirstTopic() throws {
        let older = try topic(
            addedOn: "2026-12-13", thoughts: ["2026-12-13": 1, "2026-12-14": 1, "2026-12-15": 1])
        let newer = try topic(
            addedOn: "2026-12-14", thoughts: ["2026-12-14": 3, "2026-12-15": 3, "2026-12-16": 5])

        let frequency = ThoughtFrequency(range: .week, topics: [older, newer], today: try today())

        #expect(frequency.average == 3)  // 9 thoughts on Dec 13–15
    }

    @Test("There's no average until a topic has a finished day")
    func noAverageOnFirstDay() throws {
        let topic = try topic(addedOn: "2026-12-16", thoughts: ["2026-12-16": 3])

        let frequency = ThoughtFrequency(range: .week, topics: [topic], today: try today())

        #expect(frequency.average == nil)
        #expect(frequency.bars.last?.values == [3])
    }

    @Test("With no topics, there are empty bars and nothing to compare")
    func noTopics() throws {
        let frequency = ThoughtFrequency(range: .week, topics: [], today: try today())

        #expect(frequency.bars.count == 7)
        #expect(frequency.bars.allSatisfy { $0.values.isEmpty })
        #expect(frequency.average == nil)
        #expect(frequency.change == .notEnoughHistory)
    }

    // MARK: - Change

    @Test(
        "Compares with the same number of days just before, leaving out today",
        arguments: [
            (3, 8, ThoughtFrequency.Change.thoughts(5)),
            (8, 3, .thoughts(-5)),
            (0, 5, .thoughts(5)),  // None before
            (19, 38, .thoughts(19)),  // Still few enough for thoughts
            (20, 40, .percent(100)),  // Enough for a percent
            (40, 50, .percent(25)),
            (40, 30, .percent(-25)),
            (30, 31, .percent(3)),
        ]
    )
    func change(earlier: Int, now: Int, expected: ThoughtFrequency.Change) throws {
        let topic = try topic(
            addedOn: "2026-12-04",
            thoughts: ["2026-12-04": earlier, "2026-12-10": now, "2026-12-16": 50])

        let frequency = ThoughtFrequency(range: .week, topics: [topic], today: try today())

        #expect(frequency.change == expected)
    }

    @Test("There's not enough history when a topic began after the earlier days did")
    func notEnoughHistory() throws {
        let covered = try topic(addedOn: "2026-12-04", thoughts: ["2026-12-10": 5])
        let newer = try topic(addedOn: "2026-12-05", thoughts: ["2026-12-10": 5])

        let frequency = ThoughtFrequency(
            range: .week, topics: [covered, newer], today: try today())

        #expect(frequency.change == .notEnoughHistory)
    }

    @Test(
        "6M compares its 178 finished days with the 178 before them",
        arguments: [
            ("2025-12-25", ThoughtFrequency.Change.percent(50)),
            ("2025-12-26", .notEnoughHistory),
        ]
    )
    func sixMonthChange(addedOn firstDay: String, expected: ThoughtFrequency.Change) throws {
        // The range starts on Sunday, Jun 21, so the earlier days are
        // Dec 25, 2025 to Jun 20, 2026.
        let topic = try topic(
            addedOn: firstDay, thoughts: ["2025-12-26": 30, "2026-06-21": 45])

        let frequency = ThoughtFrequency(
            range: .sixMonths, topics: [topic], today: try today(), firstWeekday: 1)

        #expect(frequency.change == expected)
    }

    // MARK: - Helpers

    private func today() throws -> LocalDay {
        try day("2026-12-16")
    }

    private func topic(addedOn firstDay: String, thoughts: [String: Int]) throws -> TopicThoughts {
        let records = try thoughts.flatMap { text, count in
            let noon = try Date(text + "T12:00:00Z", strategy: .iso8601)
            let record = ThoughtRecord(timestamp: noon, utcOffsetSeconds: 0)
            return Array(repeating: record, count: count)
        }
        return TopicThoughts(firstDay: try day(firstDay), records: records)
    }

    /// The day an ISO 8601 date such as "2026-12-16" names.
    private func day(_ iso8601: String) throws -> LocalDay {
        LocalDay(try Date(iso8601 + "T00:00:00Z", strategy: .iso8601), utcOffsetSeconds: 0)
    }
}
