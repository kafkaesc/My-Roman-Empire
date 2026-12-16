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
    var timestamp: Date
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

    init(timestamp: Date = .now) {
        self.timestamp = timestamp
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
