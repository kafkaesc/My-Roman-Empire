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

    /// Titles a screen in a navigation stack, in the bar's middle, in the
    /// text font. The bar's own title can't take a custom font, so it's kept
    /// for the back button and VoiceOver, with this shown in its place.
    func screenTitle(_ title: LocalizedStringKey) -> some View {
        navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(title)
                        .textFont(.headline)
                        .accessibilityAddTraits(.isHeader)
                }
            }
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
        titleFont.textFont(style, weight: weight, isBoldTextOn: legibilityWeight == .bold) ?? systemFont
    }

    func body(content: Content) -> some View {
        content.font(font)
    }
}
