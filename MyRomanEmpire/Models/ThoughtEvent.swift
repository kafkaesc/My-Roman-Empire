//
//  ThoughtEvent.swift
//  MyRomanEmpire
//

import CoreLocation
import Foundation
import SwiftData

/// One tap on a topic: the moment the user thought about it, and where
/// they were. Location fields are optional because permission may be denied
/// or no usable fix may be available.
@Model
final class ThoughtEvent {
    /// The absolute moment of the thought in UTC.
    var timestamp: Date
    /// The device clock's offset from UTC, in seconds, when the thought was
    /// logged, e.g., -21600 for UTC-6). This is the record of the clock time
    /// the user saw, and it never changes even if time zone rules do.
    var utcOffsetSeconds: Int
    /// The device's time zone when the thought was logged, as an IANA
    /// identifier like "America/Chicago". Kept for labels and for grouping by
    /// region. Use `utcOffsetSeconds` (via `localCalendar`) for clock times.
    var timeZoneIdentifier: String
    var latitude: Double?
    var longitude: Double?
    /// Radius of uncertainty, in meters, as reported by Core Location. At most
    /// 500, since imprecise location are not as useful/interesting.
    var horizontalAccuracy: Double?
    /// When the recorded location fix was taken, which can be up to
    /// a couple of minutes before or after `timestamp` when
    /// a cached fix was used.
    var locationTimestamp: Date?
    var topic: Topic?

    init(timestamp: Date = .now, timeZone: TimeZone = .current) {
        self.timestamp = timestamp
        // Apple's API says "GMT" but returns the offset from UTC.
        self.utcOffsetSeconds = timeZone.secondsFromGMT(for: timestamp)
        self.timeZoneIdentifier = timeZone.identifier
    }

    /// The named time zone the thought was logged in, for labels and grouping.
    /// Use `localCalendar` for clock times instead.
    var timeZone: TimeZone? {
        TimeZone(identifier: timeZoneIdentifier)
    }

    /// A calendar fixed at the UTC offset the thought was logged at, for
    /// reading the local clock values the user saw, such as the hour or
    /// weekday of `timestamp`.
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
