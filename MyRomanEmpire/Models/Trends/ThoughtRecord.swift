//
//  ThoughtRecord.swift
//  MyRomanEmpire
//

import Foundation

/// When a thought happened on the user's clock: all Trends needs to count it.
///
/// A plain copy of a `ThoughtEvent`, which belongs to the main actor, so
/// Trends can do its math off it.
nonisolated struct ThoughtRecord: Hashable {
    let day: LocalDay
    /// 0 for midnight through 23.
    let hour: Int

    init(timestamp: Date, utcOffsetSeconds: Int) {
        day = LocalDay(timestamp, utcOffsetSeconds: utcOffsetSeconds)
        let localSeconds = timestamp.timeIntervalSince1970 + Double(utcOffsetSeconds)
        let secondsIntoDay = localSeconds - Double(day.daysSince1970) * 86_400
        hour = Int(secondsIntoDay / 3_600)
    }

    /// By the UTC offset saved with the thought, so it keeps the clock time
    /// the user saw.
    @MainActor
    init(_ event: ThoughtEvent) {
        self.init(timestamp: event.timestamp, utcOffsetSeconds: event.utcOffsetSeconds)
    }
}
