//
//  TileStyle.swift
//  MyRomanEmpire
//

import SwiftUI

/// Sizes shared by a topic's tile and the card that edits it, so the card
/// lines up exactly with the tile it replaces.
enum TileStyle {
    static let width: CGFloat = 260
    static let cornerRadius: CGFloat = 24
    static let buttonSize: CGFloat = 44
    static let buttonInset: CGFloat = 8
    /// The widest the middle content can be while leaving room for a button
    /// on each side.
    static let contentWidth = width - 2 * (buttonSize + buttonInset * 2)

    /// Landscape iPhone is short, so tiles shrink to fit a 2 × 2 grid on screen.
    static func emojiSize(isCompact: Bool) -> CGFloat {
        isCompact ? 34 : 48
    }

    static func verticalPadding(isCompact: Bool) -> CGFloat {
        isCompact ? 10 : 16
    }
}
