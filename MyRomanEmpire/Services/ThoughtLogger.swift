//
//  ThoughtLogger.swift
//  MyRomanEmpire
//

import Foundation
import OSLog
import SwiftData

/// Logs thoughts about topics, each with a location when one is available.
///
/// A thought is saved right away with the best location on hand, so it has
/// one even if the user leaves the app at once. While the app stays open,
/// `refineLocation(of:)` can swap in a fix taken closer to the thought.
struct ThoughtLogger {
    let context: ModelContext
    let locations: any LocationSource

    /// Logs a thought about `topic` at `date`, with the best location
    /// available now, and saves it. If it can't be saved, it's undone and the
    /// error logged, then thrown.
    @discardableResult
    func logThought(about topic: Topic, at date: Date = .now) throws -> ThoughtEvent {
        let event = ThoughtEvent(timestamp: date)
        context.insert(event)
        topic.events.append(event)
        if let fix = locations.bestAvailableLocation(for: date) {
            event.setLocation(fix)
        }
        do {
            try context.saveOrRollBack()
        } catch {
            Logger.persistence.error("Couldn't save a thought: \(error)")
            throw error
        }
        return event
    }

    /// Waits for a fix taken closer to the moment of `event`, and records it
    /// if the event still exists and the fix beats the one it has. A failure
    /// is only logged, since the thought itself is already saved.
    func refineLocation(of event: ThoughtEvent) async {
        guard let fix = await locations.refinedLocation(for: event.timestamp) else { return }
        guard event.modelContext != nil, !event.isDeleted, event.isImproved(by: fix) else { return }
        event.setLocation(fix)
        do {
            try context.saveOrRollBack()
        } catch {
            Logger.persistence.error("Couldn't save a thought's refined location: \(error)")
        }
    }
}
