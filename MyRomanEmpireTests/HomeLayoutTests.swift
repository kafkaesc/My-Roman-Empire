//
//  HomeLayoutTests.swift
//  MyRomanEmpireTests
//

import Foundation
import Testing

@testable import MyRomanEmpire

/// `HomeLayout` is main-actor isolated, like the rest of the app.
@MainActor
struct HomeLayoutTests {
    /// A layout with nothing open, in portrait, unless told otherwise.
    private func layout(
        topics: Int,
        isCompact: Bool = false,
        isEditing: Bool = false,
        card: HomeLayout.Card? = nil,
        isCardShrinking: Bool = false,
        isTopicDeparting: Bool = false
    ) -> HomeLayout {
        HomeLayout(
            topicCount: topics,
            isCompact: isCompact,
            isEditing: isEditing,
            card: card,
            isCardShrinking: isCardShrinking,
            isTopicDeparting: isTopicDeparting
        )
    }

    private let lastSlot = Topic.maxCount - 1

    // MARK: - Grid

    @Test("Portrait is one column, and landscape a compact grid of two")
    func columns() {
        #expect(layout(topics: 2).columns == 1)
        #expect(layout(topics: 2).density == .regular)
        #expect(layout(topics: 2, isCompact: true).columns == 2)
        #expect(layout(topics: Topic.maxCount, isCompact: true).density == .compact)
    }

    @Test("A full column is snug")
    func fullColumnIsSnug() {
        #expect(layout(topics: lastSlot).density == .regular)
        #expect(layout(topics: Topic.maxCount).density == .snug)
    }

    @Test("A new card for the last slot is snug until it starts to shrink")
    func lastSlotCardIsSnug() {
        #expect(layout(topics: lastSlot, card: .new).density == .snug)
        #expect(layout(topics: lastSlot, card: .new, isCardShrinking: true).density == .regular)
        #expect(layout(topics: lastSlot, card: .existing).density == .regular)
    }

    @Test("The other tiles are dimmed only while a card is open and staying")
    func dimming() {
        #expect(!layout(topics: 2).areTilesDimmed)
        #expect(layout(topics: 2, card: .existing).areTilesDimmed)
        #expect(layout(topics: 2, card: .new).areTilesDimmed)
        #expect(!layout(topics: 2, card: .new, isCardShrinking: true).areTilesDimmed)
        #expect(!layout(topics: 2, card: .existing, isTopicDeparting: true).areTilesDimmed)
    }

    // MARK: - Bottom button

    @Test("Add Topic shows while there's room, and Done in edit mode")
    func addTopicAndDone() {
        #expect(layout(topics: 0).bottomButton == .addTopic)
        #expect(layout(topics: lastSlot).bottomButton == .addTopic)
        #expect(layout(topics: Topic.maxCount).bottomButton == nil)
        #expect(layout(topics: 2, isEditing: true).bottomButton == .done)
        #expect(layout(topics: Topic.maxCount, isEditing: true).bottomButton == .done)
        #expect(layout(topics: 2, isEditing: true, card: .existing).bottomButton == .done)
    }

    @Test("A new card keeps the button's space, except for the last slot")
    func newCardKeepsSpace() {
        #expect(layout(topics: 2, card: .new).bottomButton == .placeholder)
        #expect(layout(topics: 2, card: .new, isCardShrinking: true).bottomButton == .placeholder)
        #expect(layout(topics: lastSlot, card: .new).bottomButton == nil)
        #expect(
            layout(topics: lastSlot, card: .new, isCardShrinking: true).bottomButton == .placeholder
        )
        #expect(layout(topics: 2, card: .existing).bottomButton == nil)
    }

    @Test("In landscape with one slot left, the button fills the grid's spot")
    func buttonInGrid() {
        #expect(!layout(topics: lastSlot).isBottomButtonInGrid)
        #expect(!layout(topics: 2, isCompact: true).isBottomButtonInGrid)
        #expect(!layout(topics: Topic.maxCount, isCompact: true).isBottomButtonInGrid)

        let inGrid = layout(topics: lastSlot, isCompact: true)
        #expect(inGrid.isBottomButtonInGrid)
        #expect(inGrid.bottomButton == .addTopic)
        #expect(
            layout(topics: lastSlot, isCompact: true, card: .existing).bottomButton == .placeholder)
        #expect(layout(topics: lastSlot, isCompact: true, card: .new).bottomButton == .placeholder)
    }

    @Test("The button is padded below the tiles, and not in the grid or when there's none")
    func bottomButtonPadding() {
        #expect(layout(topics: 2).bottomButtonPadding == 24)
        #expect(layout(topics: 2, isCompact: true).bottomButtonPadding == 8)
        #expect(layout(topics: lastSlot, isCompact: true).bottomButtonPadding == 0)
        #expect(layout(topics: Topic.maxCount).bottomButtonPadding == 0)
        #expect(layout(topics: 2, card: .new).bottomButtonPadding == 24)
        #expect(layout(topics: lastSlot, card: .new).bottomButtonPadding == 0)
    }

    @Test("A shrinking card leaves the grid, unless the button comes back in its spot")
    func lastTileDeparture() {
        #expect(layout(topics: 2, card: .new).lastTileDeparture == 0)
        #expect(layout(topics: 2, card: .new, isCardShrinking: true).lastTileDeparture == 1)
        #expect(
            layout(topics: lastSlot, isCompact: true, card: .new, isCardShrinking: true)
                .lastTileDeparture == 0)
    }
}
