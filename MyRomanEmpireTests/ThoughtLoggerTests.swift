//
//  ThoughtLoggerTests.swift
//  MyRomanEmpireTests
//

import CoreLocation
import Foundation
import SwiftData
import Testing
@testable import MyRomanEmpire

/// `ThoughtLogger` and the models are main-actor isolated, like the rest of
/// the app.
@MainActor
struct ThoughtLoggerTests {
    /// A fresh, empty in-memory store for each test.
    private let container = ModelContainer.preview(withSampleData: false)
    private var context: ModelContext { container.mainContext }
    private let locations = FixedLocationSource()
    private let thoughtTime = Date(timeIntervalSince1970: 1_800_000_000)

    // MARK: - Logging

    @Test("Logs and saves a thought with the best location available now")
    func logsWithBestLocation() throws {
        let topic = makeTopic()
        locations.best = fix(secondsFromThought: -30, latitude: 41.9)

        let event = try makeLogger().logThought(about: topic, at: thoughtTime)

        #expect(topic.thoughtCount == 1)
        #expect(event.topic == topic)
        #expect(event.timestamp == thoughtTime)
        #expect(event.latitude == 41.9)
        #expect(!context.hasChanges)
    }

    @Test("Logs a thought without a location when none is usable")
    func logsWithoutLocation() throws {
        let topic = makeTopic()

        let event = try makeLogger().logThought(about: topic, at: thoughtTime)

        #expect(topic.thoughtCount == 1)
        #expect(event.latitude == nil)
        #expect(event.locationTimestamp == nil)
    }

    // MARK: - Refining

    @Test("Refining records a fix taken closer to the thought")
    func refineReplacesFartherFix() async throws {
        let logger = makeLogger()
        locations.best = fix(secondsFromThought: -60, latitude: 41.9)
        let event = try logger.logThought(about: makeTopic(), at: thoughtTime)
        let closer = fix(secondsFromThought: 2, latitude: 42.0)
        locations.refined = closer

        try await logger.refineLocation(of: event)

        #expect(event.latitude == 42.0)
        #expect(event.locationTimestamp == closer.timestamp)
    }

    @Test("Refining keeps a location that's already closer")
    func refineKeepsCloserFix() async throws {
        let logger = makeLogger()
        locations.best = fix(secondsFromThought: 2, latitude: 41.9)
        let event = try logger.logThought(about: makeTopic(), at: thoughtTime)
        locations.refined = fix(secondsFromThought: 60, latitude: 42.0)

        try await logger.refineLocation(of: event)

        #expect(event.latitude == 41.9)
    }

    @Test("Refining adds a location to a thought logged without one")
    func refineAddsMissingLocation() async throws {
        let logger = makeLogger()
        let event = try logger.logThought(about: makeTopic(), at: thoughtTime)
        locations.refined = fix(secondsFromThought: 5, latitude: 42.0)

        try await logger.refineLocation(of: event)

        #expect(event.latitude == 42.0)
    }

    // MARK: - Helpers

    private func makeLogger() -> ThoughtLogger {
        ThoughtLogger(context: context, locations: locations)
    }

    private func makeTopic() -> Topic {
        let topic = Topic(name: "The Roman Empire", emoji: "🏛️", sortOrder: 0)
        context.insert(topic)
        return topic
    }

    private func fix(secondsFromThought: TimeInterval, latitude: Double) -> CLLocation {
        CLLocation(
            coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: 12.5),
            altitude: 0,
            horizontalAccuracy: 10,
            verticalAccuracy: 10,
            timestamp: thoughtTime.addingTimeInterval(secondsFromThought)
        )
    }
}

/// Answers location requests with whatever the test set.
@MainActor
private final class FixedLocationSource: LocationSource {
    var best: CLLocation?
    var refined: CLLocation?

    func bestAvailableLocation(for date: Date) -> CLLocation? { best }

    func refinedLocation(for date: Date) async -> CLLocation? { refined }
}
