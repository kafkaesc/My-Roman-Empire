//
//  Departing.swift
//  MyRomanEmpire
//

import SwiftUI

/// See `departing(_:by:)`.
struct Departing: ViewModifier {
    let isDeparting: Bool
    let distance: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isSliding: Bool { isDeparting && !reduceMotion }

    func body(content: Content) -> some View {
        content
            .opacity(isDeparting ? 0 : 1)
            .offset(x: isSliding ? distance : 0)
    }
}

extension View {
    /// Slides a deleted tile or card `distance` to the right as it fades
    /// out. With Reduce Motion it only fades.
    ///
    /// The distance comes from outside, not from measuring the view, since
    /// a `visualEffect` around the open card's focused name field sets off
    /// an endless update loop with the keyboard lift.
    func departing(_ isDeparting: Bool, by distance: CGFloat) -> some View {
        modifier(Departing(isDeparting: isDeparting, distance: distance))
    }
}
