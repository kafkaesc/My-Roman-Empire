//
//  ThoughtEventTests.swift
//  MyRomanEmpireTests
//

import CoreLocation
import Foundation
import Testing

@testable import MyRomanEmpire

/// `ThoughtEvent` is main-actor isolated, like the rest of the app.
@MainActor
struct ThoughtEventTests {
    // MARK: - Time zone

    @Test(
        "Records the UTC offset and time zone at the moment of the thought",
        arguments: [
            ("2026-12-16T03:30:00Z", "America/Chicago", -21_600),  // CST, UTC-6
            ("2026-07-16T03:30:00Z", "America/Chicago", -18_000),  // CDT, UTC-5
            ("2026-12-16T03:30:00Z", "Asia/Tokyo", 32_400),  // UTC+9, no DST
            ("2026-12-16T03:30:00Z", "Asia/Kolkata", 19_800),  // UTC+5:30
            ("2026-12-16T03:30:00Z", "UTC", 0),
        ]
    )
    func recordsOffsetAndIdentifier(instant: String, identifier: String, expectedOffset: Int) throws
    {
        let zone = try #require(TimeZone(identifier: identifier))
        let event = ThoughtEvent(timestamp: try date(instant), timeZone: zone)

        #expect(event.utcOffsetSeconds == expectedOffset)
        // Compare with the zone's own identifier, not the one passed in:
        // Apple reports TimeZone(identifier: "UTC") as "GMT".
        #expect(event.timeZoneIdentifier == zone.identifier)
        #expect(event.timeZone == zone)
    }

    @Test(
        "localCalendar reads the clock time the user saw",
        arguments: [
            // The same instant is Tuesday evening in Chicago
            // and Wednesday midday in Tokyo.
            ("America/Chicago", 21, 30, 3),
            ("Asia/Tokyo", 12, 30, 4),
        ]
    )
    func localCalendarReadsLocalClock(identifier: String, hour: Int, minute: Int, weekday: Int)
        throws
    {
        let zone = try #require(TimeZone(identifier: identifier))
        let event = ThoughtEvent(timestamp: try date("2026-12-16T03:30:00Z"), timeZone: zone)

        let parts = event.localCalendar.dateComponents(
            [.hour, .minute, .weekday], from: event.timestamp)
        #expect(parts.hour == hour)
        #expect(parts.minute == minute)
        #expect(parts.weekday == weekday)
    }

    @Test("localCalendar uses the saved offset, not the time zone name")
    func localCalendarUsesSavedOffset() throws {
        let chicago = try #require(TimeZone(identifier: "America/Chicago"))
        let event = ThoughtEvent(timestamp: try date("2026-12-16T03:30:00Z"), timeZone: chicago)
        // Stands in for a zone whose rules changed after the thought was logged.
        event.timeZoneIdentifier = "Asia/Tokyo"

        let parts = event.localCalendar.dateComponents([.hour], from: event.timestamp)
        #expect(parts.hour == 21)
    }

    @Test("Offsets follow a daylight saving change")
    func daylightSavingChange() throws {
        // Chicago springs forward at 2:00 a.m. on March 14, 2027.
        let chicago = try #require(TimeZone(identifier: "America/Chicago"))
        let before = ThoughtEvent(timestamp: try date("2027-03-14T07:59:00Z"), timeZone: chicago)
        let after = ThoughtEvent(timestamp: try date("2027-03-14T08:01:00Z"), timeZone: chicago)

        #expect(before.utcOffsetSeconds == -21_600)
        #expect(after.utcOffsetSeconds == -18_000)

        let beforeParts = before.localCalendar.dateComponents(
            [.hour, .minute], from: before.timestamp)
        let afterParts = after.localCalendar.dateComponents(
            [.hour, .minute], from: after.timestamp)
        #expect(beforeParts.hour == 1)
        #expect(beforeParts.minute == 59)
        #expect(afterParts.hour == 3)
        #expect(afterParts.minute == 1)
    }

    // MARK: - Location

    @Test("Has no location until one is set")
    func noLocationByDefault() {
        let event = ThoughtEvent()

        #expect(event.coordinate == nil)
        #expect(event.horizontalAccuracy == nil)
        #expect(event.locationTimestamp == nil)
    }

    @Test("setLocation copies the fix's coordinate, accuracy and time")
    func setLocationCopiesFix() throws {
        let tapTime = try date("2026-12-16T03:30:00Z")
        let event = ThoughtEvent(timestamp: tapTime)
        let fix = location(
            latitude: 41.8902, longitude: 12.4922, accuracy: 25,
            timestamp: tapTime.addingTimeInterval(3))

        event.setLocation(fix)

        let coordinate = try #require(event.coordinate)
        #expect(coordinate.latitude == 41.8902)
        #expect(coordinate.longitude == 12.4922)
        #expect(event.horizontalAccuracy == 25)
        #expect(event.locationTimestamp == fix.timestamp)
    }

    @Test(
        "isImproved(by:) prefers a fix taken closer to the thought",
        arguments: [
            (30.0, 5.0, true),  // closer after the tap
            (30.0, -5.0, true),  // closer before the tap
            (5.0, 30.0, false),  // farther
            (10.0, -10.0, false),  // just as far
        ]
    )
    func isImprovedByCloserFix(
        savedSecondsAway: Double, candidateSecondsAway: Double, expected: Bool
    ) throws {
        let tapTime = try date("2026-12-16T03:30:00Z")
        let event = ThoughtEvent(timestamp: tapTime)
        event.setLocation(location(timestamp: tapTime.addingTimeInterval(savedSecondsAway)))

        let candidate = location(timestamp: tapTime.addingTimeInterval(candidateSecondsAway))
        #expect(event.isImproved(by: candidate) == expected)
    }

    @Test("isImproved(by:) accepts any fix when there is no location yet")
    func isImprovedWithoutLocation() throws {
        let tapTime = try date("2026-12-16T03:30:00Z")
        let event = ThoughtEvent(timestamp: tapTime)

        #expect(event.isImproved(by: location(timestamp: tapTime.addingTimeInterval(90))))
    }

    // MARK: - Helpers

    private func date(_ iso8601: String) throws -> Date {
        try Date(iso8601, strategy: .iso8601)
    }

    private func location(
        latitude: Double = 41.8902,
        longitude: Double = 12.4922,
        accuracy: Double = 10,
        timestamp: Date
    ) -> CLLocation {
        CLLocation(
            coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
            altitude: 0,
            horizontalAccuracy: accuracy,
            verticalAccuracy: -1,
            timestamp: timestamp
        )
    }
}
