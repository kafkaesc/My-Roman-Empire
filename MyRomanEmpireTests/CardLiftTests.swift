//
//  CardLiftTests.swift
//  MyRomanEmpireTests
//

import Foundation
import Testing

@testable import MyRomanEmpire

/// `CardLift` is main-actor isolated, like the rest of the app.
@MainActor
struct CardLiftTests {
    /// A page from 100 to 800 on screen, with an open card ending 500 below
    /// the top of the tiles, at 600, and no keyboard, unless told otherwise.
    private func lift(
        isCardOpen: Bool = true,
        isCardShrinking: Bool = false,
        isTopicDeparting: Bool = false,
        isChoosingEmoji: Bool = false,
        keyboardTop: CGFloat? = nil,
        cardBottomInTiles: CGFloat = 500
    ) -> CGFloat {
        CardLift(
            isCardOpen: isCardOpen,
            isCardShrinking: isCardShrinking,
            isTopicDeparting: isTopicDeparting,
            isChoosingEmoji: isChoosingEmoji,
            pageTop: 100,
            pageBottom: 800,
            keyboardTop: keyboardTop,
            cardBottomInTiles: cardBottomInTiles
        ).amount
    }

    @Test("A card that clears the keyboard and page bar doesn't lift")
    func clearCardDoesNotLift() {
        #expect(lift() == 0)
        #expect(lift(keyboardTop: 700) == 0)
        // Exactly `gap` above the keyboard.
        #expect(lift(keyboardTop: 600 + CardLift.gap) == 0)
    }

    @Test("A card lifts just enough to sit `gap` above the keyboard")
    func liftsAboveKeyboard() {
        #expect(lift(keyboardTop: 500) == 100 + CardLift.gap)
    }

    @Test("Without the keyboard, a card lifts to sit `gap` above the page bar")
    func liftsAbovePageBar() {
        #expect(lift(cardBottomInTiles: 750) == 50 + CardLift.gap)
    }

    @Test("A keyboard below the page's bottom doesn't count")
    func higherLimitWins() {
        #expect(lift(keyboardTop: 900, cardBottomInTiles: 750) == 50 + CardLift.gap)
    }

    @Test("While the emoji picker is open, only the page's bottom counts")
    func emojiPickerIgnoresKeyboard() {
        #expect(lift(isChoosingEmoji: true, keyboardTop: 500) == 0)
        #expect(
            lift(isChoosingEmoji: true, keyboardTop: 500, cardBottomInTiles: 750)
                == 50 + CardLift.gap
        )
    }

    @Test("Nothing lifts without an open card, or once it starts to close")
    func noLiftWhenClosing() {
        #expect(lift(isCardOpen: false, keyboardTop: 500) == 0)
        #expect(lift(isCardShrinking: true, keyboardTop: 500) == 0)
        #expect(lift(isTopicDeparting: true, keyboardTop: 500) == 0)
    }
}
