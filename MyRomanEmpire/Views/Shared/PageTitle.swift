//
//  PageTitle.swift
//  MyRomanEmpire
//

import SwiftUI

/// A page's title across its top, in the title font chosen in Settings.
struct PageTitle: View {
    let text: LocalizedStringKey

    @Environment(\.titleFont) private var titleFont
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
            .padding(.top, isCompact ? 8 : 16)
            .padding(.bottom, isCompact ? 4 : 8)
            // Keeps a shrunken title off the screen's edges.
            .padding(.horizontal, 16)
            .accessibilityAddTraits(.isHeader)
    }
}

#Preview("Cinzel") {
    PageTitle("My Roman Empire")
}

#Preview("Forum") {
    PageTitle("My Roman Empire")
        .environment(\.titleFont, .forum)
}

#Preview("Lexend") {
    PageTitle("My Roman Empire")
        .environment(\.titleFont, .lexend)
}
