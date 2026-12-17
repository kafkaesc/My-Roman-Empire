//
//  ThoughtLogger.swift
//  MyRomanEmpire
//

import Foundation
import SwiftData

/// Logs thoughts about topics, each with a location when one is available.
///
/// A thought is saved right away with the best location available, so it
/// has one even if the user leaves the app immediately. While the app stays
/// open, `refineLocation(of:)` can swap in a fix taken closer to the moment
/// of the thought.
struct ThoughtLogger {
    let context: ModelContext
    let locations: any LocationSource

    /// Logs a thought about `topic` at `date`, with the best location
    /// available now, and saves it.
    @discardableResult
    func logThought(about topic: Topic, at date: Date = .now) throws -> ThoughtEvent {
        let event = ThoughtEvent(timestamp: date)
        context.insert(event)
        topic.events.append(event)
        if let fix = locations.bestAvailableLocation(for: date) {
            event.setLocation(fix)
        }
        try context.save()
        return event
    }

    /// Waits for a fix taken closer to the moment of `event`, and records it
    /// if the event still exists and the fix beats the one it has.
    func refineLocation(of event: ThoughtEvent) async throws {
        guard let fix = await locations.refinedLocation(for: event.timestamp) else { return }
        guard event.modelContext != nil, !event.isDeleted, event.isImproved(by: fix) else { return }
        event.setLocation(fix)
        try context.save()
    }
}
