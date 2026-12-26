//
//  PageBarPlacement.swift
//  MyRomanEmpire
//

import SwiftUI
import UIKit

/// Where the page bar runs, and the room the pages leave for it, worked out
/// from the screen's shape, which way the phone is turned, and the text
/// direction. Kept out of `RootView` so the rules can be tested without
/// drawing anything.
struct PageBarPlacement {
    /// An iPhone in landscape, whose compact height puts the bar down a side.
    let isCompact: Bool
    let interfaceOrientation: UIInterfaceOrientation
    let layoutDirection: LayoutDirection

    /// The edge the bar runs along. In landscape it's the side away from the
    /// Dynamic Island, which is at the top of the phone.
    var edge: Edge {
        guard isCompact else { return .bottom }
        // Turned with its top to the left, the phone's interface is
        // `landscapeRight`.
        let isBarOnLeft = interfaceOrientation != .landscapeRight
        if isBarOnLeft == (layoutDirection == .leftToRight) { return .leading }
        return .trailing
    }

    /// How far the bar reaches up from the bottom of the safe area, or 0 when
    /// it runs down a side.
    var bottomDepth: CGFloat {
        if edge == .bottom { return PageBar.depth }
        return 0
    }

    /// Where a side bar sits in its full-screen frame.
    var sideAlignment: Alignment {
        if edge == .trailing { return .trailing }
        return .leading
    }

    /// The room the pages leave on their leading or trailing side: the
    /// screen's margin there, or a side bar's depth if it reaches farther.
    func room(on side: Edge, in insets: EdgeInsets) -> CGFloat {
        let margin = side == .leading ? insets.leading : insets.trailing
        guard edge == side else { return margin }
        return max(margin, PageBar.depth)
    }
}
