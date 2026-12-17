//
//  KeyboardTracking.swift
//  MyRomanEmpire
//

import SwiftUI
import UIKit

/// Keeps a binding set to where the top of the keyboard will be, in screen
/// points, or `nil` while it's hidden. It's set as the keyboard starts to
/// move, inside `animation`, so views can move along with it.
struct KeyboardTracking: ViewModifier {
    @Binding var keyboardTop: CGFloat?
    let animation: Animation

    func body(content: Content) -> some View {
        content
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { note in
                guard let frame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
                withAnimation(animation) { keyboardTop = frame.minY }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
                withAnimation(animation) { keyboardTop = nil }
            }
    }
}

extension View {
    /// Keeps `keyboardTop` set to where the top of the keyboard will be, in
    /// screen points, or `nil` while it's hidden, changing it in `animation`.
    func trackKeyboardTop(_ keyboardTop: Binding<CGFloat?>, animation: Animation) -> some View {
        modifier(KeyboardTracking(keyboardTop: keyboardTop, animation: animation))
    }
}
