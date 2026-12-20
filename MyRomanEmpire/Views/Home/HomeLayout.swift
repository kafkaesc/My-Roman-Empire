//
//  HomeLayout.swift
//  MyRomanEmpire
//

import Foundation

/// How the Home page sets out its tiles and the button below them, worked
/// out from how many topics there are, the screen's shape, and whether a
/// card or edit mode is open. Kept out of `HomeView` so the rules can be
/// tested without drawing anything.
struct HomeLayout {
    enum Card {
        /// A new topic's card, which grows out of the Add Topic button.
        case new
        /// An existing topic's card, in place of its tile.
        case existing
    }

    enum BottomButton {
        /// Ends edit mode.
        case done
        case addTopic
        /// Holds the Add Topic button's space while it's away.
        case placeholder
    }

    let topicCount: Int
    /// An iPhone in landscape, whose compact height is too short for a
    /// column of tiles. It uses a 2 × 2 grid with smaller tiles
    /// and tighter spacing.
    let isCompact: Bool
    let isEditing: Bool
    let card: Card?
    /// Whether a discarded new card is shrinking back
    /// into the Add Topic button.
    let isCardShrinking: Bool
    /// Whether a deleted topic's tile or card is sliding away.
    let isTopicDeparting: Bool

    var columns: Int { isCompact ? 2 : 1 }

    /// With every topic slot full, the column tightens so all the tiles fit
    /// above the page bar. A new card for the last slot counts as soon as it
    /// opens, and stops counting once it starts to shrink, so the tiles
    /// tighten and loosen in the same motion as the card.
    var density: TileDensity {
        if isCompact { return .compact }
        let filledSlots = topicCount + (isAddingLastTopic && !isCardShrinking ? 1 : 0)
        if filledSlots == Topic.maxCount { return .snug }
        return .regular
    }

    /// The other tiles are dimmed while a card is open. They brighten as a
    /// discarded card shrinks, or a deleted one slides away, in the same
    /// motion.
    var areTilesDimmed: Bool { card != nil && !isCardShrinking && !isTopicDeparting }

    /// Done in edit mode, Add Topic while there's room for another topic, or
    /// a placeholder where the button's space is kept. `nil` for none.
    var bottomButton: BottomButton? {
        if isEditing { return .done }
        if card == nil && topicCount < Topic.maxCount { return .addTopic }
        if isAddTopicButtonSpaceKept || isBottomButtonInGrid { return .placeholder }
        return nil
    }

    /// In landscape with three topics, the bottom button sits in the
    /// grid's empty fourth spot instead of a row of its own, which there
    /// isn't the height for. With fewer topics it stays centered below them,
    /// and with four there's no Add Topic button.
    ///
    /// The spot is always filled, by a placeholder if need be, so the third
    /// tile doesn't move to the middle of its row and back.
    var isBottomButtonInGrid: Bool { isCompact && topicCount == Topic.maxCount - 1 }

    /// The space below the bottom button, when there's one below the tiles.
    var bottomButtonPadding: CGFloat {
        guard !isBottomButtonInGrid, bottomButton != nil else { return 0 }
        return isCompact ? 8 : 24
    }

    /// While a new card shrinks, the other tiles move to where they'll be
    /// without it, and it moves to the Add Topic button's spot below them,
    /// in the same motion. In the grid, the button comes back to the card's
    /// own spot, so nothing moves. See `TileGridLayout.lastTileDeparture`.
    var lastTileDeparture: Double { isCardShrinking && !isBottomButtonInGrid ? 1 : 0 }

    /// Whether the open card is a new topic that fills the last slot, so no
    /// Add Topic button comes back once it's saved.
    private var isAddingLastTopic: Bool { card == .new && topicCount == Topic.maxCount - 1 }

    /// While a new card is open, the Add Topic button's space is kept, so
    /// the tiles can make room for the button as the card shrinks, rather
    /// than when the button comes back.
    ///
    /// A card for the last slot is the exception: once it's saved there's no
    /// button, so its space would only add room to scroll. The space comes
    /// back only if the card is discarded, as it starts to shrink.
    private var isAddTopicButtonSpaceKept: Bool {
        guard !isEditing, card == .new else { return false }
        return !isAddingLastTopic || isCardShrinking
    }
}
