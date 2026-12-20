//
//  ScreenTitle.swift
//  MyRomanEmpire
//

import SwiftUI

/// See `screenTitle(_:)`.
struct ScreenTitle: ViewModifier {
    let title: LocalizedStringKey

    func body(content: Content) -> some View {
        content
            .navigationTitle(title)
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

extension View {
    /// Titles a screen in a navigation stack, in the bar's middle, in the
    /// text font. The bar's own title can't take a custom font, so it's kept
    /// for the back button and VoiceOver, with this shown in its place.
    func screenTitle(_ title: LocalizedStringKey) -> some View {
        modifier(ScreenTitle(title: title))
    }
}
