//
//  AddTopicButton.swift
//  MyRomanEmpire
//

import SwiftUI

/// The button that opens a new topic's card, which grows out of it and, if
/// discarded, shrinks back into it.
///
/// Only one box ever shows. On opening, the card starts as an exact copy of
/// the button, drawn over the card's own background, as the button vanishes
/// in the same frame. The box then grows into the card's spot while the copy
/// fades into the card's look.
///
/// Closing runs backward, with `shrinkingIntoAddTopicButton(_:from:to:)`.
/// Once the card matches the button exactly, it goes and the button comes
/// back in the same frame.
struct AddTopicButton: View {
    /// Shared with a new card's background, so the card grows out of the
    /// button.
    let morphID: AnyHashable
    let namespace: Namespace.ID
    let action: () -> Void

    /// A new card's transition in, from covered by the button's copy to
    /// uncovered, in the same animation as its growth.
    static let cardInsertion = AnyTransition.modifier(
        active: CoverStrength(strength: 1),
        identity: CoverStrength(strength: 0)
    )

    /// Vanishes at once, since the card's copy of the button shows from that
    /// same frame, and fades back in after a new topic is saved. After a
    /// discard it returns unanimated, as the card has become its copy.
    static let transition = AnyTransition.asymmetric(
        insertion: .opacity,
        removal: .opacity.animation(.linear(duration: 0))
    )

    var body: some View {
        Button(action: action) { Self.label }
            .buttonStyle(.prominent)
            // Marks the button's frame for a new card to grow out of.
            .background {
                Color.clear
                    .matchedGeometryEffect(id: morphID, in: namespace)
            }
    }

    /// Holds the button's space while it's away, showing nothing.
    static var placeholder: some View {
        Button {
        } label: {
            label
        }
        .buttonStyle(.prominent)
        .hidden()
    }

    private static var label: some View {
        Label("Add Topic", systemImage: "plus")
    }

    /// A copy of the button's look, filling the frame it's given: exact at a
    /// `strength` of 1, and empty at 0. The label shows only near full
    /// strength, when the copy is near the button's size, while the color
    /// fades the whole way.
    ///
    /// Both stay in the view at 0, only invisible, since a view added partway
    /// through the keyboard lift would skip to where the lift ends.
    static func cover(strength: Double) -> some View {
        ZStack {
            Rectangle()
                .fill(.tint)
                .opacity(strength)
            label
                .textFont(ProminentButtonStyle.textStyle)
                .foregroundStyle(ProminentButtonStyle.foreground)
                .fixedSize()
                .opacity(max(0, (strength - 0.6) / 0.4))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

extension EnvironmentValues {
    /// How strongly a new card's background is covered by the Add Topic
    /// button's copy, from 0 (not at all) to 1 (exactly the button).
    @Entry var addTopicButtonCover: Double = 0
}

/// Passes the cover's strength down to a new card's background, at every
/// step of the transition, since it's animatable.
private struct CoverStrength: ViewModifier, Animatable {
    var strength: Double

    var animatableData: Double {
        get { strength }
        set { strength = newValue }
    }

    func body(content: Content) -> some View {
        content.environment(\.addTopicButtonCover, strength)
    }
}
