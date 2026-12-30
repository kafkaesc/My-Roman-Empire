//
//  TrendsCard.swift
//  MyRomanEmpire
//

import SwiftUI

/// A card on the Trends page: its title over what it shows, on the tiles'
/// square-cornered gray.
struct TrendsCard<Content: View>: View {
    let title: LocalizedStringKey
    let content: Content

    init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .textFont(.headline)
                .accessibilityAddTraits(.isHeader)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.fill.tertiary, in: .rect)
    }
}

#Preview {
    TrendsCard("How often") {
        Text("Coming soon")
    }
    .padding()
}
