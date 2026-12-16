//
//  LocationProvider.swift
//  MyRomanEmpire
//

import CoreLocation
import Foundation
import Observation

/// Supplies the device location for logged thoughts.
///
/// Permission is first requested the first time a location is needed
/// (the first "+" press), not at launch.
@Observable
final class LocationProvider {
    private(set) var latestLocation: CLLocation?

    @ObservationIgnored private var updatesTask: Task<Void, Never>?
    @ObservationIgnored private var session: CLServiceSession?
    @ObservationIgnored private var isStationary = false
    @ObservationIgnored private var waiters: [UUID: CheckedContinuation<CLLocation?, Never>] = [:]
    @ObservationIgnored private let statusManager = CLLocationManager()

    var isAuthorized: Bool {
        switch statusManager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways: true
        default: false
        }
    }

    func start() {
        guard updatesTask == nil else { return }
        session = CLServiceSession(authorization: .whenInUse)
        updatesTask = Task { [weak self] in
            do {
                for try await update in CLLocationUpdate.liveUpdates() {
                    guard let self else { return }
                    self.handle(update)
                }
            } catch {
                // The stream ended; waiters are released below.
            }
            self?.resumeAllWaiters(with: nil)
        }
    }

    func stop() {
        updatesTask?.cancel()
        updatesTask = nil
        session?.invalidate()
        session = nil
        resumeAllWaiters(with: nil)
    }

    /// Returns a recent location, waiting briefly for a fresh fix if needed.
    /// Returns nil if permission is denied or no fix arrives before the timeout.
    func currentLocation(maxAge: TimeInterval = 60, timeout: Duration = .seconds(20)) async -> CLLocation? {
        if let latestLocation, isStationary || -latestLocation.timestamp.timeIntervalSinceNow <= maxAge {
            return latestLocation
        }
        start()
        let id = UUID()
        return await withCheckedContinuation { continuation in
            waiters[id] = continuation
            Task { [weak self] in
                try? await Task.sleep(for: timeout)
                self?.resumeWaiter(id, with: nil)
            }
        }
    }

    private func handle(_ update: CLLocationUpdate) {
        isStationary = update.stationary
        if let location = update.location {
            latestLocation = location
            resumeAllWaiters(with: location)
        } else if update.authorizationDenied || update.authorizationDeniedGlobally || update.authorizationRestricted {
            resumeAllWaiters(with: nil)
        }
    }

    private func resumeWaiter(_ id: UUID, with location: CLLocation?) {
        waiters.removeValue(forKey: id)?.resume(returning: location)
    }

    private func resumeAllWaiters(with location: CLLocation?) {
        let pending = waiters
        waiters.removeAll()
        for continuation in pending.values {
            continuation.resume(returning: location)
        }
    }
}
