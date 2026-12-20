//
//  PreviewData.swift
//  MyRomanEmpire
//

#if DEBUG
import Foundation
import SwiftData

extension ModelContainer {
    /// An in-memory container for previews and tests.
    static func preview(withSampleData: Bool) -> ModelContainer {
        // An in-memory container of fixed types fails only on a programming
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
                let event = ThoughtEvent(
                    timestamp: .now.addingTimeInterval(Double(-hoursAgo) * 3600))
                container.mainContext.insert(event)
                topic.events.append(event)
            }
        }
        return container
    }
}
#endif
