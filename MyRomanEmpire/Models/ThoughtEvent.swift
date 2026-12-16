//
//  ThoughtEvent.swift
//  MyRomanEmpire
//

import CoreLocation
import Foundation
import SwiftData

/// One press of "+": the moment the user thought about a topic, and where they were.
/// Location fields are optional because permission may be denied or a fix may not arrive.
@Model
final class ThoughtEvent {
    var timestamp: Date
    var latitude: Double?
    var longitude: Double?
    /// Radius of uncertainty in meters, as reported by Core Location.
    var horizontalAccuracy: Double?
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
    }
}
