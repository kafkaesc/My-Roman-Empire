//
//  FadeInOnAppear.swift
//  MyRomanEmpire
//

import SwiftUI

/// See `fadeInOnAppear()`.
struct FadeInOnAppear: ViewModifier {
    @State private var isVisible = false

    func body(content: Content) -> some View {
        content
            .opacity(isVisible ? 1 : 0)
            .onAppear {
                withAnimation(Motion.reveal) {
                    isVisible = true
                }
            }
    }
}

extension View {
    /// Fades the view in as it appears, even when it appears without
    /// animation.
    func fadeInOnAppear() -> some View {
        modifier(FadeInOnAppear())
    }
}
