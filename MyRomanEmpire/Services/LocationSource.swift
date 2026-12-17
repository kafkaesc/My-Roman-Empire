//
//  LocationSource.swift
//  MyRomanEmpire
//

import CoreLocation
import Foundation

/// Where logged thoughts get their locations. `LocationProvider` is the real
/// one. Tests use a stand-in with fixed answers.
protocol LocationSource {
    /// The best usable location available right now for a thought logged at
    /// `date`, or `nil` if none is recent or accurate enough.
    func bestAvailableLocation(for date: Date) -> CLLocation?

    /// Waits for a fix taken at about the moment of `date`, or returns the
    /// best location available if none arrives in time.
    func refinedLocation(for date: Date) async -> CLLocation?
}
