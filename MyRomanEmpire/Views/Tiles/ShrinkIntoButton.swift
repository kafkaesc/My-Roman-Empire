//
//  ShrinkIntoButton.swift
//  MyRomanEmpire
//

import SwiftUI

/// See `shrinkingIntoAddTopicButton(_:from:to:)`. It's animatable, so the
/// box's size and color follow one curve.
struct ShrinkIntoButton: ViewModifier, Animatable {
    var progress: Double
    let cardSize: CGSize
    let buttonSize: CGSize

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    /// On from the box's first step, so the card always has either its own
    /// background or the box.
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
            .clipShape(
                ShrinkingBox(size: isShrinking ? CGSize(width: boxWidth, height: boxHeight) : nil)
            )
            .overlay {
                ZStack {
                    Rectangle()
                        .fill(.fill.tertiary)
                    AddTopicButton.cover(strength: progress)
                }
                .frame(width: boxWidth, height: boxHeight)
                // Always there, only invisible until shrinking starts, since
                // added partway through the keyboard lift, it would skip to
                // where the lift ends.
                .opacity(isShrinking ? 1 : 0)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
    }
}

extension View {
    /// While `isShrinking`, shrinks a discarded new card into the Add Topic
    /// button: a box over the card shrinks around its center from `cardSize`
    /// to `buttonSize` as it turns into a copy of the button, with the card
    /// clipped to it.
    ///
    /// The tiles' layout moves the card to the button's spot in the same
    /// animation, so the box keeps its place among the tiles as they close up,
    /// loosen, and drop with the keyboard.
    func shrinkingIntoAddTopicButton(
        _ isShrinking: Bool, from cardSize: CGSize, to buttonSize: CGSize
    ) -> some View {
        modifier(
            ShrinkIntoButton(
                progress: isShrinking ? 1 : 0,
                cardSize: cardSize,
                buttonSize: buttonSize
            ))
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
        return Path(
            CGRect(
                x: rect.midX - size.width / 2,
                y: rect.midY - size.height / 2,
                width: size.width,
                height: size.height
            ))
    }
}
