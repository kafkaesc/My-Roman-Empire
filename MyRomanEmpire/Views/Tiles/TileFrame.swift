//
//  TileFrame.swift
//  MyRomanEmpire
//

import SwiftUI

/// Sizes a tile's or card's content and puts the tile's rounded background
/// behind it, so a card lines up exactly with the tile it replaces.
///
/// The background shares `morphID` with whatever it grows out of or into.
/// `tintOpacity` washes it with the tint color, for a card that starts out
/// the color of the Add Topic button.
struct TileFrame: ViewModifier {
    let morphID: AnyHashable
    let namespace: Namespace.ID
    var tintOpacity: Double = 0

    @Environment(\.verticalSizeClass) private var verticalSizeClass

    func body(content: Content) -> some View {
        content
            // Leave room on both sides for the buttons.
            .frame(maxWidth: TileStyle.contentWidth)
            .frame(width: TileStyle.width)
            // Stretch to the height offered, so tiles side by side in a grid
            // row match the tallest. With no height offered it keeps its
            // natural size.
            .frame(maxHeight: .infinity)
            .padding(.vertical, TileStyle.verticalPadding(isCompact: verticalSizeClass == .compact))
            .background {
                RoundedRectangle(cornerRadius: TileStyle.cornerRadius)
                    .fill(.fill.tertiary)
                    .overlay {
                        RoundedRectangle(cornerRadius: TileStyle.cornerRadius)
                            .fill(.tint)
                            .opacity(tintOpacity)
                    }
                    .matchedGeometryEffect(id: morphID, in: namespace)
            }
    }
}

extension View {
    /// Sizes the view as a tile, on the tile's rounded background. See
    /// `TileFrame`.
    func tileFrame(morphID: AnyHashable, in namespace: Namespace.ID, tintOpacity: Double = 0) -> some View {
        modifier(TileFrame(morphID: morphID, namespace: namespace, tintOpacity: tintOpacity))
    }
}
