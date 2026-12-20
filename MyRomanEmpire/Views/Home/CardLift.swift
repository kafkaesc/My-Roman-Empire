//
//  CardLift.swift
//  MyRomanEmpire
//

import Foundation

/// How far the Home page lifts its tiles so the open card sits `gap` above
/// the keyboard, or above the bottom of the page, where the page bar starts,
/// whichever is higher. Kept out of `HomeView` so it can be tested without
/// drawing anything.
struct CardLift {
    /// Space kept between the open card and the keyboard or page bar.
    static let gap: CGFloat = 16

    let isCardOpen: Bool
    /// Whether a discarded new card is shrinking back into the Add Topic
    /// button.
    let isCardShrinking: Bool
    /// Whether a deleted topic's card is sliding away.
    let isTopicDeparting: Bool
    /// While the emoji picker is open, the keyboard is for its search, so
    /// only the page's bottom counts.
    let isChoosingEmoji: Bool
    /// The page's top and bottom on screen. The tiles start at its top.
    let pageTop: CGFloat
    let pageBottom: CGFloat
    /// Where the top of the keyboard is on screen, or `nil` when it's hidden.
    let keyboardTop: CGFloat?
    /// How far the open card's bottom is below the top of the tiles.
    let cardBottomInTiles: CGFloat

    /// Zero when the card already clears both, and once it starts to close.
    var amount: CGFloat {
        guard isCardOpen, !isCardShrinking, !isTopicDeparting else { return 0 }
        var limit = pageBottom
        if let keyboardTop, !isChoosingEmoji {
            limit = min(limit, keyboardTop)
        }
        let cardBottomOnScreen = pageTop + cardBottomInTiles
        return max(0, cardBottomOnScreen + Self.gap - limit)
    }
}
