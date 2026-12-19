//
//  PageTitle.swift
//  MyRomanEmpire
//

import SwiftUI

/// A page's title across its top, in the app's serif style.
struct PageTitle: View {
    let text: LocalizedStringKey

    @Environment(\.verticalSizeClass) private var verticalSizeClass

    init(_ text: LocalizedStringKey) {
        self.text = text
    }

    private var isCompact: Bool { verticalSizeClass == .compact }

    var body: some View {
        Text(text)
            .font(.system(.largeTitle, design: .serif, weight: .bold))
            .padding(.top, isCompact ? 8 : 24)
            .padding(.bottom, isCompact ? 4 : 16)
            .accessibilityAddTraits(.isHeader)
    }
}
