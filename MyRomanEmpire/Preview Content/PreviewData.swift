//
//  PreviewData.swift
//  MyRomanEmpire
//

#if DEBUG
import Foundation
import SwiftData

extension ModelContainer {
    /// An in-memory container for SwiftUI previews.
    static func preview(withSampleData: Bool) -> ModelContainer {
        // Previews and tests can't continue without a container, and an
        // in-memory one with these fixed types only fails on a programming
        // error, so crashing is the clearest report.
        let container = try! ModelContainer(
            for: Topic.self, ThoughtEvent.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        guard withSampleData else { return container }

        let samples: [(String, String, Int)] = [
            ("The Roman Empire", "🏛️", 12),
            ("Pizza", "🍕", 5),
            ("Kimchi", "🐶", 27),
        ]
        for (index, (name, emoji, count)) in samples.enumerated() {
            let topic = Topic(name: name, emoji: emoji, sortOrder: index)
            container.mainContext.insert(topic)
            for hoursAgo in 0..<count {
                let event = ThoughtEvent(timestamp: .now.addingTimeInterval(Double(-hoursAgo) * 3600))
                container.mainContext.insert(event)
                topic.events.append(event)
            }
        }
        return container
    }
}
#endif
