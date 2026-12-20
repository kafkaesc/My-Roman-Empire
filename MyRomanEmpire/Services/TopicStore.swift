//
//  TopicStore.swift
//  MyRomanEmpire
//

import Foundation
import OSLog
import SwiftData

/// Saves and deletes topics. A change that can't be saved is undone and its
/// error logged, then thrown for the caller to report.
struct TopicStore {
    let context: ModelContext

    /// Updates the topic being edited, or adds a new topic after the others
    /// unless the limit has been reached. Does nothing if the draft can't be
    /// saved.
    func save(_ draft: TopicDraft) throws {
        guard draft.canSave else { return }
        do {
            if let topic = draft.topic {
                topic.name = draft.trimmedName
                topic.emoji = draft.emoji
            } else {
                guard try context.fetchCount(FetchDescriptor<Topic>()) < Topic.maxCount else {
                    return
                }
                let sortOrder = try nextSortOrder()
                context.insert(
                    Topic(name: draft.trimmedName, emoji: draft.emoji, sortOrder: sortOrder))
            }
            try context.saveOrRollBack()
        } catch {
            Logger.persistence.error("Couldn't save a topic: \(error)")
            throw error
        }
    }

    /// Deletes `topic` and the thoughts logged about it.
    func delete(_ topic: Topic) throws {
        context.delete(topic)
        do {
            try context.saveOrRollBack()
        } catch {
            Logger.persistence.error("Couldn't delete a topic: \(error)")
            throw error
        }
    }

    /// One past the last topic's sort order, or 0 for the first topic.
    private func nextSortOrder() throws -> Int {
        var last = FetchDescriptor<Topic>(sortBy: [SortDescriptor(\.sortOrder, order: .reverse)])
        last.fetchLimit = 1
        return (try context.fetch(last).first?.sortOrder ?? -1) + 1
    }
}
