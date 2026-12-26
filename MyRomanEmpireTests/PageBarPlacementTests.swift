//
//  PageBarPlacementTests.swift
//  MyRomanEmpireTests
//

import SwiftUI
import Testing
import UIKit

@testable import MyRomanEmpire

/// `PageBarPlacement` is main-actor isolated, like the rest of the app.
@MainActor
struct PageBarPlacementTests {
    /// Side margins narrower than the bar, and different, so using the wrong
    /// side's shows.
    private let insets = EdgeInsets(top: 0, leading: 50, bottom: 0, trailing: 60)

    @Test(
        "Without a compact height, the bar runs along the bottom",
        arguments: [UIInterfaceOrientation.portrait, .landscapeLeft, .landscapeRight, .unknown],
        [LayoutDirection.leftToRight, .rightToLeft]
    )
    func bottomBar(orientation: UIInterfaceOrientation, direction: LayoutDirection) {
        let placement = placement(isCompact: false, orientation: orientation, direction: direction)

        #expect(placement.edge == .bottom)
        #expect(placement.bottomDepth == PageBar.depth)
    }

    @Test(
        "In landscape, the bar runs down the side away from the Dynamic Island",
        arguments: [
            // The phone's top to the right, so the bar is on the left.
            (UIInterfaceOrientation.landscapeLeft, LayoutDirection.leftToRight, Edge.leading),
            (.landscapeLeft, .rightToLeft, .trailing),
            // The phone's top to the left, so the bar is on the right.
            (.landscapeRight, .leftToRight, .trailing),
            (.landscapeRight, .rightToLeft, .leading),
            // Before the orientation is first reported, it's on the left.
            (.unknown, .leftToRight, .leading),
        ]
    )
    func sideBar(orientation: UIInterfaceOrientation, direction: LayoutDirection, expected: Edge) {
        let placement = placement(orientation: orientation, direction: direction)

        #expect(placement.edge == expected)
        #expect(placement.bottomDepth == 0)
    }

    @Test("A side bar lines up with its own edge")
    func sideAlignment() {
        #expect(placement(orientation: .landscapeLeft).sideAlignment == .leading)
        #expect(placement(orientation: .landscapeRight).sideAlignment == .trailing)
    }

    @Test("The pages leave room for a side bar on its side, and the margin on the other")
    func roomForSideBar() {
        let leadingBar = placement(orientation: .landscapeLeft)
        #expect(leadingBar.room(on: .leading, in: insets) == PageBar.depth)
        #expect(leadingBar.room(on: .trailing, in: insets) == 60)

        let trailingBar = placement(orientation: .landscapeRight)
        #expect(trailingBar.room(on: .leading, in: insets) == 50)
        #expect(trailingBar.room(on: .trailing, in: insets) == PageBar.depth)
    }

    @Test("A margin wider than the side bar is kept")
    func wideMargin() {
        let margin = PageBar.depth + 10
        let wideInsets = EdgeInsets(top: 0, leading: margin, bottom: 0, trailing: 0)

        #expect(placement(orientation: .landscapeLeft).room(on: .leading, in: wideInsets) == margin)
    }

    @Test("With the bar along the bottom, the pages leave only the margins")
    func roomForBottomBar() {
        let placement = placement(isCompact: false, orientation: .portrait)

        #expect(placement.room(on: .leading, in: insets) == 50)
        #expect(placement.room(on: .trailing, in: insets) == 60)
    }

    // MARK: - Helpers

    /// An iPhone in landscape, with left-to-right text, unless told otherwise.
    private func placement(
        isCompact: Bool = true,
        orientation: UIInterfaceOrientation,
        direction: LayoutDirection = .leftToRight
    ) -> PageBarPlacement {
        PageBarPlacement(
            isCompact: isCompact, interfaceOrientation: orientation, layoutDirection: direction)
    }
}
