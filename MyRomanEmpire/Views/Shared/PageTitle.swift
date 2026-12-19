//
//  PageTitle.swift
//  MyRomanEmpire
//

import SwiftUI

/// A page's title across its top, in the title font chosen in Settings.
struct PageTitle: View {
    let text: LocalizedStringKey

    @AppStorage(TitleFont.storageKey) private var titleFont = TitleFont.cinzel
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    init(_ text: LocalizedStringKey) {
        self.text = text
    }

    private var isCompact: Bool { verticalSizeClass == .compact }

    var body: some View {
        Text(text)
            .font(titleFont.font)
            .lineLimit(1)
            // Shrinks rather than wraps at the largest text sizes, since
            // Cinzel's capitals run wide.
            .minimumScaleFactor(0.6)
            .padding(.top, isCompact ? 8 : 24)
            .padding(.bottom, isCompact ? 4 : 16)
            .accessibilityAddTraits(.isHeader)
    }
}

#Preview("Cinzel") {
    PageTitle("My Roman Empire")
}

#Preview("Forum") {
    PageTitle("My Roman Empire")
        .defaultAppStorage(.titleFontPreview(.forum))
}

#Preview("Lexend") {
    PageTitle("My Roman Empire")
        .defaultAppStorage(.titleFontPreview(.lexend))
}

private extension UserDefaults {
    /// A throwaway store with `titleFont` chosen, for previews.
    static func titleFontPreview(_ titleFont: TitleFont) -> UserDefaults {
        // Force unwrap is fine in previews: a suite name other than the
        // app's own always gives a store.
        let defaults = UserDefaults(suiteName: "PageTitlePreview.\(titleFont.rawValue)")!
        defaults.set(titleFont.rawValue, forKey: TitleFont.storageKey)
        return defaults
    }
}
