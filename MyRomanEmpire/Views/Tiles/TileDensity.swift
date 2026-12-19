//
//  TileDensity.swift
//  MyRomanEmpire
//

import SwiftUI

/// How tightly the tiles, and the card that edits one, are set. The home
/// screen chooses it, and every tile and card reads it from the environment,
/// so a card always lines up exactly with the tile it replaces.
enum TileDensity {
    /// A column with room to spare.
    case regular
    /// A column holding every topic there's room for, set tighter so all of
    /// them fit above the page bar without scrolling, on an iPhone 16 Pro
    /// or larger.
    case snug
    /// Landscape iPhone, which is short, in a 2 × 2 grid of smaller tiles.
    case compact

    var emojiSize: CGFloat {
        switch self {
        case .regular: 48
        case .snug: 44
        case .compact: 34
        }
    }

    /// The space above and below a tile's content.
    var verticalPadding: CGFloat {
        switch self {
        case .regular: 16
        case .snug, .compact: 10
        }
    }

    /// The space between tiles.
    var spacing: CGFloat {
        switch self {
        case .regular: 24
        case .snug, .compact: 12
        }
    }

    /// The space above the first row of tiles.
    var topPadding: CGFloat {
        switch self {
        case .regular: 16
        case .snug, .compact: 8
        }
    }

    /// The space below the last row of tiles.
    var bottomPadding: CGFloat {
        switch self {
        case .regular: 24
        case .snug, .compact: 12
        }
    }

    /// The font of a tile's thought count.
    var countFont: Font {
        switch self {
        case .regular, .snug: .title.bold().monospacedDigit()
        case .compact: .title2.bold().monospacedDigit()
        }
    }
}

extension EnvironmentValues {
    /// How tightly tiles and cards are set. See `TileDensity`.
    @Entry var tileDensity = TileDensity.regular
}
