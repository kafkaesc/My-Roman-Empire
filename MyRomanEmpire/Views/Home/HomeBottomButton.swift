//
//  HomeBottomButton.swift
//  MyRomanEmpire
//

import SwiftUI

/// The button below the Home page's tiles, or in the grid's empty spot:
/// Done, Add Topic, or a placeholder. See `HomeLayout.bottomButton`.
struct HomeBottomButton: View {
    let kind: HomeLayout.BottomButton?
    /// Shared with a new card's background, so the card grows out of the
    /// Add Topic button.
    let addTopicMorphID: AnyHashable
    let namespace: Namespace.ID
    let onDone: () -> Void
    let onAddTopic: () -> Void
    /// Reports the Add Topic button's size whenever it's laid out.
    let onAddTopicSizeChange: (CGSize) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        switch kind {
        case .done:
            Button("Done", action: onDone)
                .buttonStyle(.prominent)
        case .addTopic:
            AddTopicButton(morphID: addTopicMorphID, namespace: namespace, action: onAddTopic)
                .onGeometryChange(for: CGSize.self) { geometry in
                    geometry.size
                } action: { size in
                    onAddTopicSizeChange(size)
                }
                // A new card grows out of a copy of the button and shrinks
                // back into one, so the button itself only vanishes and
                // reappears. With Reduce Motion the card fades, so the button
                // fades too.
                .transition(reduceMotion ? Motion.quickFadeOut : AddTopicButton.transition)
        case .placeholder:
            AddTopicButton.placeholder
        case nil:
            EmptyView()
        }
    }
}

#Preview {
    @Previewable @Namespace var namespace
    VStack(spacing: 24) {
        HomeBottomButton(
            kind: .addTopic,
            addTopicMorphID: AnyHashable("preview"),
            namespace: namespace,
            onDone: {},
            onAddTopic: {},
            onAddTopicSizeChange: { _ in }
        )
        HomeBottomButton(
            kind: .done,
            addTopicMorphID: AnyHashable("preview"),
            namespace: namespace,
            onDone: {},
            onAddTopic: {},
            onAddTopicSizeChange: { _ in }
        )
    }
}
