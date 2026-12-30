//
//  PreviewData.swift
//  MyRomanEmpire
//

#if DEBUG
import Foundation
import SwiftData

extension ModelContainer {
    /// An in-memory container for previews and tests, empty or holding a
    /// `SampleHistory`.
    static func preview(withSampleData: Bool) -> ModelContainer {
        // An in-memory container of fixed types fails only on a programming
        // error, so crashing is the clearest report.
        let container = try! ModelContainer(
            for: Topic.self, ThoughtEvent.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        guard withSampleData else { return container }
        container.mainContext.insert(SampleHistory())
        return container
    }
}

extension ModelContext {
    /// Inserts the sample topics and their thoughts. The topics keep their
    /// order, and take the colors in turn.
    func insert(_ history: SampleHistory) {
        let topics = history.topics.enumerated().map { index, sample in
            Topic(
                name: sample.name, emoji: sample.emoji, sortOrder: index,
                color: TopicColor(rawValue: index), createdAt: sample.createdAt)
        }
        for topic in topics {
            insert(topic)
        }
        for thought in history.thoughts {
            let event = ThoughtEvent(timestamp: thought.timestamp, timeZone: thought.timeZone)
            insert(event)
            event.topic = topics[thought.topicIndex]
        }
    }
}
#endif
