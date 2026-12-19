//
//  ComingSoonPage.swift
//  MyRomanEmpire
//

import SwiftUI

/// A page that isn't built yet: its title, and "Coming soon" in the middle.
struct ComingSoonPage: View {
    let title: LocalizedStringKey

    var body: some View {
        VStack(spacing: 0) {
            PageTitle(title)
            Spacer()
            Text("Coming soon")
                .textFont(.title3)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    ComingSoonPage(title: "Trends")
}
