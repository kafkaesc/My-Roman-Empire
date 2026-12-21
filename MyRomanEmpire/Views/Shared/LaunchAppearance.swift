//
//  LaunchAppearance.swift
//  MyRomanEmpire
//

import SwiftUI
import UIKit

/// Sets the window to the chosen appearance when the app opens, at once.
/// Later changes come from Settings, which reveals them.
private struct LaunchAppearance: UIViewRepresentable {
    let appearance: Appearance

    func makeUIView(context: Context) -> ApplierView {
        ApplierView(appearance: appearance)
    }

    func updateUIView(_ view: ApplierView, context: Context) {}

    /// An invisible view that sets its window's style once it has a window.
    final class ApplierView: UIView {
        private let appearance: Appearance

        init(appearance: Appearance) {
            self.appearance = appearance
            super.init(frame: .zero)
            isUserInteractionEnabled = false
        }

        required init?(coder: NSCoder) { nil }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            window?.overrideUserInterfaceStyle = appearance.interfaceStyle
        }
    }
}

extension View {
    /// Sets the window to `appearance` when the app opens. Changing it
    /// afterward does nothing here; see `revealsAppearance(_:isRevealing:)`.
    func launchAppearance(_ appearance: Appearance) -> some View {
        background(LaunchAppearance(appearance: appearance))
    }
}
