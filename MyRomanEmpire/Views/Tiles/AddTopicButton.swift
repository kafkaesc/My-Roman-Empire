//
//  AddTopicButton.swift
//  MyRomanEmpire
//

import SwiftUI

/// The button that opens a new topic's card. The card grows out of it, and
/// shrinks back into it when the card is discarded.
///
/// Only one box shows at any moment. Opening, the card starts as an exact
/// copy of the button, label and all, drawn over the card's background. The
/// button vanishes in the same frame, so the swap can't be seen. Then that
/// one box moves and grows into the card's spot while the label fades out
/// and the button's color fades to the card's.
///
/// Closing runs the same way backward, with `shrinkingIntoAddTopicButton`:
/// the card shrinks and moves into the button's spot while it turns back
/// into a copy of the button. Once it matches exactly, the card goes and the
/// button comes back in the same frame.
struct AddTopicButton: View {
    /// Shared with a new card's background, so the card grows out of the
    /// button.
    let morphID: AnyHashable
    let namespace: Namespace.ID
    let action: () -> Void

    /// The new card's transition in: from covered by the button's copy to
    /// uncovered. It runs in the same animation as the card's growth, so the
    /// fading keeps step with it.
    static let cardInsertion = AnyTransition.modifier(
        active: CoverStrength(strength: 1),
        identity: CoverStrength(strength: 0)
    )

    /// The button's transition. It vanishes at once, since the card's copy
    /// of it shows from that same frame. A card shrinking back into it
    /// becomes its exact copy first, so it comes back at once too. After a
    /// new topic is saved, it fades in.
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

    /// Takes up the button's space without showing anything, to keep the
    /// space while the button is away.
    static var placeholder: some View {
        Button {} label: { label }
            .buttonStyle(.prominent)
            .hidden()
    }

    private static var label: some View {
        Label("Add Topic", systemImage: "plus")
    }

    /// A copy of the button's look, filling whatever frame it's given. At a
    /// `strength` of 1 it matches the button exactly, and at 0 it's empty.
    /// The label shows only near full strength, when the copy is near the
    /// button's size, and the color fades over the whole way.
    ///
    /// Both are always there, only invisible at 0. A view added partway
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

extension View {
    /// Shrinks a discarded new card into the Add Topic button while
    /// `isShrinking`: a box drawn over the card shrinks from `cardSize`, the
    /// card's size when it started, to `buttonSize`, around the card's
    /// center, while it turns into a copy of the button. The card is clipped
    /// to the box, so its fading content stays inside it.
    ///
    /// The tiles' layout moves the card to the button's spot in the same
    /// steps, so the box keeps its place among the tiles as they close up the
    /// card's spot, loosen when the last slot frees up, and drop as the
    /// keyboard goes. The card's background is hidden while the box shows.
    func shrinkingIntoAddTopicButton(_ isShrinking: Bool, from cardSize: CGSize, to buttonSize: CGSize) -> some View {
        modifier(ShrinkIntoButton(
            progress: isShrinking ? 1 : 0,
            cardSize: cardSize,
            buttonSize: buttonSize
        ))
    }
}

/// Passes the cover's strength down to a new card's background. It's
/// animatable, so it passes every step between the two ends of the
/// transition, not just the ends.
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

/// See `shrinkingIntoAddTopicButton(_:from:to:)`. It's animatable, so the
/// box's size and color follow one curve.
private struct ShrinkIntoButton: ViewModifier, Animatable {
    var progress: Double
    let cardSize: CGSize
    let buttonSize: CGSize

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    /// Switched at the same step as the box's first move, so the card is
    /// never left with neither its own background nor the box.
    private var isShrinking: Bool { progress > 0 }

    private var boxWidth: CGFloat {
        cardSize.width + (buttonSize.width - cardSize.width) * progress
    }

    private var boxHeight: CGFloat {
        cardSize.height + (buttonSize.height - cardSize.height) * progress
    }

    func body(content: Content) -> some View {
        content
            .environment(\.isTileBackgroundHidden, isShrinking)
            .clipShape(ShrinkingBox(size: isShrinking ? CGSize(width: boxWidth, height: boxHeight) : nil))
            .overlay {
                ZStack {
                    Rectangle()
                        .fill(.fill.tertiary)
                    AddTopicButton.cover(strength: progress)
                }
                .frame(width: boxWidth, height: boxHeight)
                // Always there, only invisible until the card starts
                // shrinking. Added then, partway through the keyboard lift,
                // it would skip to where the lift ends instead of moving with
                // the tiles.
                .opacity(isShrinking ? 1 : 0)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
    }
}

/// A box of `size` centered in the view it clips. Without a size it clips
/// nothing, leaving room for a card growing out of a button some way off.
private struct ShrinkingBox: Shape {
    let size: CGSize?

    func path(in rect: CGRect) -> Path {
        guard let size else {
            return Path(rect.insetBy(dx: -10_000, dy: -10_000))
        }
        return Path(CGRect(
            x: rect.midX - size.width / 2,
            y: rect.midY - size.height / 2,
            width: size.width,
            height: size.height
        ))
    }
}
