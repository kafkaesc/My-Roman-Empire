//
//  TextFont.swift
//  MyRomanEmpire
//

import SwiftUI

extension View {
    /// Sets text in `style`: in Lexend when it's the chosen title font, and
    /// in the system font otherwise, either way heavier with Bold Text on.
    /// Use it in place of `font(_:)` for text, so the setting reaches it.
    func textFont(_ style: Font.TextStyle, weight: Font.Weight? = nil) -> some View {
        modifier(TextFont(style: style, weight: weight))
    }
}

private struct TextFont: ViewModifier {
    let style: Font.TextStyle
    let weight: Font.Weight?

    @Environment(\.legibilityWeight) private var legibilityWeight
    @Environment(\.titleFont) private var titleFont

    private var systemFont: Font {
        guard let weight else { return .system(style) }
        return .system(style).weight(weight)
    }

    private var font: Font {
        titleFont.textFont(style, weight: weight, isBoldTextOn: legibilityWeight == .bold)
            ?? systemFont
    }

    func body(content: Content) -> some View {
        content.font(font)
    }
}
