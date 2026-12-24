//
//  StreakTests.swift
//  MyRomanEmpireTests
//

import Foundation
import Testing

@testable import MyRomanEmpire

/// Today is Wednesday, December 16, 2026 throughout.
struct StreakTests {
    // MARK: - Runs

    @Test(
        "The current run counts back from today, or from yesterday while today has no thought",
        arguments: [
            (["2026-12-14", "2026-12-15", "2026-12-16"], 3),
            (["2026-12-13", "2026-12-14", "2026-12-15"], 3),  // None yet today
            (["2026-12-12", "2026-12-14", "2026-12-15"], 2),  // Dec 13 was missed
            (["2026-12-14"], 0),  // Yesterday was missed
        ]
    )
    func currentRun(days: [String], expected: Int) throws {
        let topic = try topic(addedOn: "2026-11-01", thoughtsOn: days)

        #expect(Streak(topics: [topic], today: try today()).current == expected)
    }

    @Test("The best run is the longest, even long ago")
    func bestRun() throws {
        let topic = try topic(
            addedOn: "2026-11-01",
            thoughtsOn: [
                "2026-11-01", "2026-11-02", "2026-11-03", "2026-11-04", "2026-11-05",
                "2026-12-15", "2026-12-16",
            ])

        let streak = Streak(topics: [topic], today: try today())

        #expect(streak.best == 5)
        #expect(streak.current == 2)
    }

    @Test("A run counts a day with a thought on any of the topics")
    func runAcrossTopics() throws {
        let first = try topic(addedOn: "2026-11-01", thoughtsOn: ["2026-12-14"])
        let second = try topic(addedOn: "2026-11-01", thoughtsOn: ["2026-12-15"])

        #expect(Streak(topics: [first, second], today: try today()).current == 2)
    }

    // MARK: - Calendar

    @Test("The calendar holds 20 weeks from the first weekday, ending with this one")
    func calendarWeeks() throws {
        let topic = try topic(addedOn: "2026-12-01", thoughtsOn: [])

        let weeks = Streak(topics: [topic], today: try today(), firstWeekday: 1).weeks

        #expect(weeks.count == 20)
        #expect(weeks.allSatisfy { $0.count == 7 && $0[0].day.weekday == 1 })
        #expect(weeks.first?.first?.day == (try day("2026-08-02")))
        #expect(weeks.last?.last?.day == (try day("2026-12-19")))
    }

    @Test(
        "Days before the first topic and after today have no level",
        arguments: [
            ("2026-11-30", nil),  // Before the topic was added
            ("2026-12-01", 0),
            ("2026-12-16", 0),  // Today
            ("2026-12-17", nil),  // Tomorrow
        ] as [(String, Int?)]
    )
    func calendarEdges(text: String, expected: Int?) throws {
        let topic = try topic(addedOn: "2026-12-01", thoughtsOn: [])

        let target = try day(text)
        let days = Streak(topics: [topic], today: try today(), firstWeekday: 1).weeks.joined()

        #expect(days.first { $0.day == target }?.level == expected)
    }

    @Test("Levels rise to 4 for the busiest day, and any thought shows")
    func calendarLevels() throws {
        let counts = [
            "2026-11-30": 0, "2026-12-01": 1, "2026-12-02": 2, "2026-12-03": 3, "2026-12-04": 4,
            "2026-12-05": 8,
        ]
        let topic = try topic(
            addedOn: "2026-11-01",
            thoughtsOn: counts.flatMap { day, count in Array(repeating: day, count: count) })

        let days = Streak(topics: [topic], today: try today(), firstWeekday: 1).weeks.joined()
        let levels = try counts.keys.sorted().map { text in
            let target = try day(text)
            return days.first { $0.day == target }?.level
        }

        #expect(levels == [0, 1, 1, 2, 2, 4])
    }

    @Test("With no topics, there are no runs and no levels")
    func noTopics() throws {
        let streak = Streak(topics: [], today: try today())

        #expect(streak.current == 0)
        #expect(streak.best == 0)
        #expect(streak.weeks.joined().allSatisfy { $0.level == nil })
    }

    // MARK: - Helpers

    private func today() throws -> LocalDay {
        try day("2026-12-16")
    }

    /// A topic with a thought at noon for each listed day, repeats included.
    private func topic(addedOn firstDay: String, thoughtsOn days: [String]) throws -> TopicThoughts
    {
        let records = try days.map { text in
            let noon = try Date(text + "T12:00:00Z", strategy: .iso8601)
            return ThoughtRecord(timestamp: noon, utcOffsetSeconds: 0)
        }
        return TopicThoughts(firstDay: try day(firstDay), records: records)
    }

    /// The day an ISO 8601 date such as "2026-12-16" names.
    private func day(_ iso8601: String) throws -> LocalDay {
        LocalDay(try Date(iso8601 + "T00:00:00Z", strategy: .iso8601), utcOffsetSeconds: 0)
    }
}
