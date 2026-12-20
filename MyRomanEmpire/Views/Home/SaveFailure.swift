//
//  SaveFailure.swift
//  MyRomanEmpire
//

import SwiftUI

/// A change on the Home page that couldn't be saved, and was undone. See
/// `saveFailureAlert(for:)`.
enum SaveFailure {
    /// A card's new or edited topic. The card stays open.
    case topic
    /// Deleting the named topic.
    case deletion(topicName: String)
    /// Logging a thought about the named topic.
    case thought(topicName: String)

    var title: LocalizedStringKey {
        switch self {
        case .topic: "Couldn't Save Topic"
        case .deletion: "Couldn't Delete Topic"
        case .thought: "Couldn't Log Thought"
        }
    }

    /// Saving fails almost only when storage is full, so each message
    /// suggests that, and says how things stand.
    var message: Text {
        switch self {
        case .topic:
            Text(
                "Your device may be out of storage. Your changes are still in the card, so you can try again."
            )
        case .deletion(let topicName):
            Text("Your device may be out of storage. “\(topicName)” wasn't deleted.")
        case .thought(let topicName):
            Text("Your device may be out of storage. Tap “\(topicName)” to try again.")
        }
    }
}

extension View {
    /// Says what couldn't be saved while `failure` is set. Dismissing it sets
    /// it back to `nil`.
    func saveFailureAlert(for failure: Binding<SaveFailure?>) -> some View {
        modifier(SaveFailureAlert(failure: failure))
    }
}

private struct SaveFailureAlert: ViewModifier {
    @Binding var failure: SaveFailure?

    func body(content: Content) -> some View {
        content
            .alert(
                failure?.title ?? "",
                isPresented: Binding(
                    get: { failure != nil },
                    set: { if !$0 { failure = nil } }
                ),
                presenting: failure
            ) { _ in
                Button("OK") {}
            } message: { failure in
                failure.message
            }
    }
}
