//
//  LocationProvider.swift
//  MyRomanEmpire
//

import CoreLocation
import Foundation
import Observation

/// Supplies the device location for logged thoughts: the best fix on hand
/// right away, and while the app stays open, one taken closer to the tap. See
/// `ThoughtLogger`.
///
/// Locations are recorded only with Precise Location on. Without it, fixes
/// are accurate only to a few kilometers, so taps are saved without one.
///
/// Permission is asked for on the first tap on a topic.
@Observable
final class LocationProvider: LocationSource {
    /// How far, in seconds, a fix's time may be from a tap and still count.
    static let maxFixAge: TimeInterval = 120
    /// How long a tap waits for a fresher fix before settling for the best
    /// one available.
    static let refineTimeout: Duration = .seconds(20)
    /// The largest uncertainty accepted, in meters.
    static let maxUncertainty: CLLocationAccuracy = 500
    /// A fix taken within this many seconds of a tap counts as taken at the
    /// tap.
    static let freshWindow: TimeInterval = 10

    private(set) var latestLocation: CLLocation?

    @ObservationIgnored private var updatesTask: Task<Void, Never>?
    @ObservationIgnored private var session: CLServiceSession?
    @ObservationIgnored private var isStationary = false
    @ObservationIgnored private var waiters: [UUID: Waiter] = [:]
    @ObservationIgnored private let manager = CLLocationManager()

    private struct Waiter {
        let date: Date
        let continuation: CheckedContinuation<CLLocation?, Never>
    }

    var isAuthorized: Bool {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways: true
        default: false
        }
    }

    /// Whether permission is granted with Precise Location off, in which case
    /// nothing would be recorded, so updates aren't worth running.
    var isApproximateOnly: Bool {
        isAuthorized && manager.accuracyAuthorization == .reducedAccuracy
    }

    func start() {
        guard updatesTask == nil, !isApproximateOnly else { return }
        session = CLServiceSession(authorization: .whenInUse)
        updatesTask = Task { [weak self] in
            do {
                for try await update in CLLocationUpdate.liveUpdates() {
                    guard let self else { return }
                    self.handle(update)
                }
            } catch {
                // The stream ended; waiters are settled below.
            }
            self?.settleAllWaiters()
        }
    }

    /// Stops updates. Taps still waiting get the best location available now.
    func stop() {
        updatesTask?.cancel()
        updatesTask = nil
        session?.invalidate()
        session = nil
        settleAllWaiters()
    }

    /// This app's latest fix or the one iOS has cached, whichever was taken
    /// closer to `date`, or `nil` if neither is recent or accurate enough.
    func bestAvailableLocation(for date: Date) -> CLLocation? {
        [latestLocation, manager.location]
            .compactMap { $0 }
            .filter { isUsable($0, for: date) }
            .min { timeDistance($0, date) < timeDistance($1, date) }
    }

    /// Waits, while the app stays open, for a fix taken at about the moment of
    /// `date`. After `refineTimeout`, or if the app leaves first, returns the
    /// best location available at that point instead.
    func refinedLocation(for date: Date) async -> CLLocation? {
        if isApproximateOnly { return nil }
        if let best = bestAvailableLocation(for: date), isFresh(best, for: date) {
            return best
        }
        start()
        let id = UUID()
        return await withCheckedContinuation { continuation in
            waiters[id] = Waiter(date: date, continuation: continuation)
            Task { [weak self] in
                try? await Task.sleep(for: Self.refineTimeout)
                self?.settleWaiter(id)
            }
        }
    }

    // MARK: - Updates

    private func handle(_ update: CLLocationUpdate) {
        isStationary = update.stationary
        if update.accuracyLimited {
            // Precise Location was turned off, such as at the permission
            // prompt, so no fix will be usable. Settle the waiting taps now.
            settleAllWaiters()
        } else if let location = update.location {
            latestLocation = location
            for (id, waiter) in waiters
            where isUsable(location, for: waiter.date) && isFresh(location, for: waiter.date) {
                waiters.removeValue(forKey: id)
                waiter.continuation.resume(returning: location)
            }
        } else if update.authorizationDenied || update.authorizationDeniedGlobally
            || update.authorizationRestricted
        {
            settleAllWaiters()
        }
    }

    private func settleWaiter(_ id: UUID) {
        guard let waiter = waiters.removeValue(forKey: id) else { return }
        waiter.continuation.resume(returning: bestAvailableLocation(for: waiter.date))
    }

    private func settleAllWaiters() {
        for id in Array(waiters.keys) {
            settleWaiter(id)
        }
    }

    // MARK: - Rules

    /// Whether `fix` is good enough to record for a thought logged at `date`.
    private func isUsable(_ fix: CLLocation, for date: Date) -> Bool {
        guard manager.accuracyAuthorization == .fullAccuracy else { return false }
        // A negative accuracy means Core Location considers the fix invalid.
        guard fix.horizontalAccuracy >= 0, fix.horizontalAccuracy <= Self.maxUncertainty else {
            return false
        }
        // While stationary, the latest fix is still where the device is,
        // no matter how old.
        if isStationary, fix === latestLocation { return true }
        return timeDistance(fix, date) <= Self.maxFixAge
    }

    /// Whether `fix` was taken at about the moment of `date`, so there is no
    /// point waiting for a better one.
    private func isFresh(_ fix: CLLocation, for date: Date) -> Bool {
        (isStationary && fix === latestLocation) || timeDistance(fix, date) <= Self.freshWindow
    }

    private func timeDistance(_ fix: CLLocation, _ date: Date) -> TimeInterval {
        abs(fix.timestamp.timeIntervalSince(date))
    }
}
