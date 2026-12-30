//
//  Motion.swift
//  MyRomanEmpire
//

import SwiftUI

/// The app's shared animations and transitions, so views that move together
/// stay in step when one is tuned.
enum Motion {
    /// How long, in seconds, a card takes to grow out of what it replaces,
    /// matching the keyboard, which slides in at the same time.
    static let morphDuration: TimeInterval = 0.32

    /// A close match for the keyboard's curve, for opening or closing a card,
    /// so the card, the tiles and the keyboard move as one.
    static let morph = Animation.smooth(duration: morphDuration)

    /// Buttons sliding into a tile or card, a card's content appearing, the
    /// emoji picker opening and closing, and the empty home page fading in.
    static let reveal = Animation.smooth(duration: 0.35)

    /// Tiles moving to new spots, after rotating or to close up a deleted
    /// tile's spot, the pages sliding to one chosen in the page bar, and the
    /// Trends page switching topics.
    static let reflow = Animation.smooth(duration: 0.4)

    /// A deleted tile or card sliding away before the others close up its
    /// spot. It speeds up as it goes, like something pushed off screen.
    static let depart = Animation.easeIn(duration: 0.28)

    /// How long, in seconds, a new appearance takes to spread from the
    /// Appearance setting's icon across the screen.
    static let appearanceRevealDuration: TimeInterval = 0.8

    /// How long, in seconds, the old appearance takes to fade away instead,
    /// with Reduce Motion.
    static let appearanceFadeDuration: TimeInterval = 0.3

    /// A tile, or the page bar's emblem, pressing in under a finger and
    /// springing back.
    static let press = Animation.snappy(duration: 0.15)

    /// A view fading away as a shape morphs out of it, quickly enough that
    /// the shape carries the motion instead of a lingering copy.
    static let quickFade = Animation.easeOut(duration: 0.15)

    /// Fades in, and fades out with `quickFade`, for views that morph into
    /// another.
    static let quickFadeOut = AnyTransition.asymmetric(
        insertion: .opacity,
        removal: .opacity.animation(quickFade)
    )

    /// Buttons sliding down into a tile or card from its top edge. With
    /// Reduce Motion they fade instead.
    static func slideFromTop(reduceMotion: Bool) -> AnyTransition {
        reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity)
    }
}
