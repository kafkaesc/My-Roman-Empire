//
//  ThoughtRecordTests.swift
//  MyRomanEmpireTests
//

import Foundation
import Testing

@testable import MyRomanEmpire

/// `ThoughtEvent` is main-actor isolated, like the rest of the app.
@MainActor
struct ThoughtRecordTests {
    @Test(
        "Copies the day and hour the user saw",
        arguments: [
            // The same moment is Tuesday evening in Chicago
            // and Wednesday midday in Tokyo.
            ("2026-12-16T03:30:00Z", "America/Chicago", "2026-12-15", 21),
            ("2026-12-16T03:30:00Z", "Asia/Tokyo", "2026-12-16", 12),
            ("2026-12-16T05:59:00Z", "America/Chicago", "2026-12-15", 23),  // 11:59 p.m.
            ("2026-12-16T18:45:00Z", "Asia/Kolkata", "2026-12-17", 0),  // 12:15 a.m., UTC+5:30
        ]
    )
    func copiesLocalDayAndHour(instant: String, identifier: String, expectedDay: String, hour: Int)
        throws
    {
        let zone = try #require(TimeZone(identifier: identifier))
        let record = ThoughtRecord(ThoughtEvent(timestamp: try date(instant), timeZone: zone))

        #expect(record.day == (try day(expectedDay)))
        #expect(record.hour == hour)
    }

    @Test("Uses the saved offset, not the time zone name")
    func usesSavedOffset() throws {
        let chicago = try #require(TimeZone(identifier: "America/Chicago"))
        let event = ThoughtEvent(timestamp: try date("2026-12-16T03:30:00Z"), timeZone: chicago)
        // Stands in for a zone whose rules changed after the thought was logged.
        event.timeZoneIdentifier = "Asia/Tokyo"

        let record = ThoughtRecord(event)
        #expect(record.day == (try day("2026-12-15")))
        #expect(record.hour == 21)
    }

    @Test(
        "Hours follow a daylight saving change",
        arguments: [
            // Chicago springs forward at 2:00 a.m. on March 14, 2027.
            ("2027-03-14T07:59:00Z", 1),
            ("2027-03-14T08:01:00Z", 3),
        ]
    )
    func daylightSavingHours(instant: String, hour: Int) throws {
        let chicago = try #require(TimeZone(identifier: "America/Chicago"))
        let record = ThoughtRecord(ThoughtEvent(timestamp: try date(instant), timeZone: chicago))

        #expect(record.day == (try day("2027-03-14")))
        #expect(record.hour == hour)
    }

    // MARK: - Helpers

    private func date(_ iso8601: String) throws -> Date {
        try Date(iso8601, strategy: .iso8601)
    }

    /// The day an ISO 8601 date such as "2026-12-16" names.
    private func day(_ iso8601: String) throws -> LocalDay {
        LocalDay(try date(iso8601 + "T00:00:00Z"), utcOffsetSeconds: 0)
    }
}
