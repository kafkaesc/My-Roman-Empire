//
//  ProminentButtonStyle.swift
//  MyRomanEmpire
//

import SwiftUI

/// A square-cornered button filled with the tint color, for the screen's main
/// action, such as Add Topic or Done.
///
/// It's drawn from plain shapes, unlike the system's prominent style, so a
/// new card can start out looking exactly like the Add Topic button.
struct ProminentButtonStyle: ButtonStyle {
    static let textStyle = Font.TextStyle.body
    static let foreground = Color.white

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .textFont(Self.textStyle)
            .foregroundStyle(Self.foreground)
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(.tint, in: .rect)
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

extension ButtonStyle where Self == ProminentButtonStyle {
    /// A square-cornered button filled with the tint color. See
    /// `ProminentButtonStyle`.
    static var prominent: ProminentButtonStyle { ProminentButtonStyle() }
}
