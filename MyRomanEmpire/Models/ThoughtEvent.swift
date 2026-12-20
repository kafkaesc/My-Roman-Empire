//
//  ThoughtEvent.swift
//  MyRomanEmpire
//

import CoreLocation
import Foundation
import SwiftData

/// One tap on a topic:
/// - when the user thought about it
/// - if a usable location was available, where they were
@Model
final class ThoughtEvent {
    var timestamp: Date
    /// The clock's offset from UTC when the thought was logged, in seconds,
    /// such as -21600 for UTC-6. It keeps the clock time the user saw, even if
    /// time zone rules change later.
    var utcOffsetSeconds: Int
    /// The time zone the thought was logged in, such as "America/Chicago".
    var timeZoneIdentifier: String
    var latitude: Double?
    var longitude: Double?
    /// The fix's uncertainty radius, in meters. Never over 500, since rougher
    /// fixes aren't recorded.
    var horizontalAccuracy: Double?
    /// When the fix was taken: within two minutes of `timestamp`, or earlier
    /// if the device hadn't moved since.
    var locationTimestamp: Date?
    var topic: Topic?

    init(timestamp: Date = .now, timeZone: TimeZone = .current) {
        self.timestamp = timestamp
        // Apple's API says "GMT" but returns the offset from UTC.
        self.utcOffsetSeconds = timeZone.secondsFromGMT(for: timestamp)
        self.timeZoneIdentifier = timeZone.identifier
    }

    /// For labels and grouping by region. Read clock times with
    /// `localCalendar` instead.
    var timeZone: TimeZone? {
        TimeZone(identifier: timeZoneIdentifier)
    }

    /// A calendar at the UTC offset the thought was logged at, for reading the
    /// clock time the user saw, such as its hour or weekday.
    var localCalendar: Calendar {
        var calendar = Calendar.current
        if let offsetZone = TimeZone(secondsFromGMT: utcOffsetSeconds) {
            calendar.timeZone = offsetZone
        }
        return calendar
    }

    var coordinate: CLLocationCoordinate2D? {
        guard let latitude, let longitude else { return nil }
        return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    func setLocation(_ location: CLLocation) {
        latitude = location.coordinate.latitude
        longitude = location.coordinate.longitude
        horizontalAccuracy = location.horizontalAccuracy
        locationTimestamp = location.timestamp
    }

    /// Whether `fix` was taken closer to the moment of this thought than the
    /// location already recorded, or there is none yet.
    func isImproved(by fix: CLLocation) -> Bool {
        guard latitude != nil, let locationTimestamp else { return true }
        let current = abs(locationTimestamp.timeIntervalSince(timestamp))
        let candidate = abs(fix.timestamp.timeIntervalSince(timestamp))
        return candidate < current
    }
}
