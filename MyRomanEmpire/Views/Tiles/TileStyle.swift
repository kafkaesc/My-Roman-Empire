//
//  TileStyle.swift
//  MyRomanEmpire
//

import SwiftUI

/// Sizes shared by a topic's tile and the card that edits it, so the card
/// lines up exactly with the tile it replaces.
enum TileStyle {
    static let width: CGFloat = 260
    static let buttonSize: CGFloat = 44
    static let buttonInset: CGFloat = 8
    /// The widest the middle content can be while leaving room for a button
    /// on each side.
    static let contentWidth = width - 2 * (buttonSize + buttonInset * 2)
}
