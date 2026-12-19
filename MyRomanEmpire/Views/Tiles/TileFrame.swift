//
//  TileFrame.swift
//  MyRomanEmpire
//

import SwiftUI

/// Sizes a tile's or card's content and puts the tile's square-cornered background
/// behind it, so a card lines up exactly with the tile it replaces.
///
/// The background shares `morphID` with whatever it grows out of or into.
/// While a new card grows out of the Add Topic button, the button's look
/// covers the background. See `AddTopicButton`.
struct TileFrame: ViewModifier {
    let morphID: AnyHashable
    let namespace: Namespace.ID

    @Environment(\.addTopicButtonCover) private var addTopicButtonCover
    @Environment(\.isTileBackgroundHidden) private var isBackgroundHidden
    @Environment(\.tileDensity) private var density

    func body(content: Content) -> some View {
        content
            // Leave room on both sides for the buttons.
            .frame(maxWidth: TileStyle.contentWidth)
            .frame(width: TileStyle.width)
            // Stretch to the height offered, so tiles side by side in a grid
            // row match the tallest. With no height offered it keeps its
            // natural size.
            .frame(maxHeight: .infinity)
            .padding(.vertical, density.verticalPadding)
            .background {
                Rectangle()
                    .fill(.fill.tertiary)
                    .overlay {
                        AddTopicButton.cover(strength: addTopicButtonCover)
                    }
                    .opacity(isBackgroundHidden ? 0 : 1)
                    // At once, since what takes its place shows at once.
                    // Faded, it would linger behind as a second card.
                    .animation(nil, value: isBackgroundHidden)
                    .matchedGeometryEffect(id: morphID, in: namespace)
            }
    }
}

extension EnvironmentValues {
    /// Whether a tile's or card's background is hidden, such as while a
    /// discarded new card's box shrinks into the Add Topic button in its
    /// place.
    @Entry var isTileBackgroundHidden = false
}

extension View {
    /// Sizes the view as a tile, on the tile's background. See
    /// `TileFrame`.
    func tileFrame(morphID: AnyHashable, in namespace: Namespace.ID) -> some View {
        modifier(TileFrame(morphID: morphID, namespace: namespace))
    }
}
