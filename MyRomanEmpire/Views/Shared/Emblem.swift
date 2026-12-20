//
//  Emblem.swift
//  MyRomanEmpire
//

import SwiftUI

/// The MRE logo in a dark circle with a gold ring, as on the page bar and
/// the About screen.
struct Emblem: View {
    let size: CGFloat
    /// The ring stays gold whatever the logo's color.
    var logoColor: Color = .brandGold

    private static let ringWidth: CGFloat = 3

    /// The space around the logo: 7 points at the page bar's 76, and in
    /// proportion at other sizes.
    private var logoInset: CGFloat { size * 7 / 76 }

    var body: some View {
        // A template, so it takes `logoColor`. It's all one color.
        Image(.mreLogo)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .foregroundStyle(logoColor)
            .padding(logoInset)
            .frame(width: size, height: size)
            .background(.brandDark, in: .circle)
            .overlay {
                Circle()
                    .strokeBorder(.brandGold, lineWidth: Self.ringWidth)
            }
    }
}

#Preview {
    HStack(spacing: 24) {
        Emblem(size: 76)
        Emblem(size: 76, logoColor: .white.opacity(0.4))
        Emblem(size: 96)
    }
}
