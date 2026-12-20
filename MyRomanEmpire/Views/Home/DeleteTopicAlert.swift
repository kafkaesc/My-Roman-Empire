//
//  DeleteTopicAlert.swift
//  MyRomanEmpire
//

import SwiftUI

/// See `deleteTopicAlert(for:onDelete:)`.
struct DeleteTopicAlert: ViewModifier {
    @Binding var topic: Topic?
    let onDelete: (Topic) -> Void

    func body(content: Content) -> some View {
        content
            .alert(
                "Delete Topic?",
                isPresented: Binding(
                    get: { topic != nil },
                    set: { if !$0 { topic = nil } }
                ),
                presenting: topic
            ) { topic in
                Button("Delete", role: .destructive) { onDelete(topic) }
                Button("Cancel", role: .cancel) {}
            } message: { topic in
                message(for: topic)
            }
    }

    /// Counts the logged thoughts that go with the topic, if there are any.
    private func message(for topic: Topic) -> Text {
        switch topic.thoughtCount {
        case 0:
            Text("“\(topic.name)” will be permanently deleted.")
        case 1:
            Text("“\(topic.name)” and its 1 logged thought will be permanently deleted.")
        default:
            Text(
                "“\(topic.name)” and all \(topic.thoughtCount) logged thoughts will be permanently deleted."
            )
        }
    }
}

extension View {
    /// Asks whether to delete `topic` while it's set, and calls `onDelete`
    /// with it if the answer is yes. Either answer sets it back to `nil`.
    func deleteTopicAlert(for topic: Binding<Topic?>, onDelete: @escaping (Topic) -> Void)
        -> some View
    {
        modifier(DeleteTopicAlert(topic: topic, onDelete: onDelete))
    }
}
