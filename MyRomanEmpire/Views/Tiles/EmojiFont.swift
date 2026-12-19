//
//  EmojiFont.swift
//  MyRomanEmpire
//

import SwiftUI

/// Sets a tile's or card's emoji in a system font of `size`, animatably. A
/// font's size doesn't animate on its own, so it would jump while the tiles
/// around it resize.
struct EmojiFont: ViewModifier, Animatable {
    var size: CGFloat

    var animatableData: CGFloat {
        get { size }
        set { size = newValue }
    }

    func body(content: Content) -> some View {
        content.font(.system(size: size))
    }
}

extension View {
    /// Sets an emoji in a system font of `size`, which animates.
    func emojiFont(size: CGFloat) -> some View {
        modifier(EmojiFont(size: size))
    }
}
