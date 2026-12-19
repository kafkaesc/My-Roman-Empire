//
//  InterfaceOrientationReader.swift
//  MyRomanEmpire
//

import SwiftUI
import UIKit

/// Reports which way the window's interface is turned, now and whenever it
/// changes. That includes a half turn from one landscape to the other, which
/// changes no sizes, so SwiftUI's size classes and geometry can't tell.
private struct InterfaceOrientationReader: UIViewRepresentable {
    let onChange: (UIInterfaceOrientation) -> Void

    func makeUIView(context: Context) -> ReaderView {
        ReaderView()
    }

    func updateUIView(_ view: ReaderView, context: Context) {
        view.onChange = onChange
    }

    /// An invisible view that watches its window scene's geometry.
    final class ReaderView: UIView {
        var onChange: ((UIInterfaceOrientation) -> Void)?
        private var observation: NSKeyValueObservation?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            isUserInteractionEnabled = false
            observation = window?.windowScene?.observe(\.effectiveGeometry, options: [.initial, .new]) { [weak self] scene, _ in
                let orientation = scene.effectiveGeometry.interfaceOrientation
                // Reported on the next turn of the main queue, since the
                // first report comes while SwiftUI is still placing this
                // view, when it can't take state changes.
                DispatchQueue.main.async {
                    MainActor.assumeIsolated {
                        self?.onChange?(orientation)
                    }
                }
            }
        }
    }
}

extension View {
    /// Calls `action` with the window's interface orientation when the view
    /// appears and whenever the interface turns.
    func onInterfaceOrientationChange(perform action: @escaping (UIInterfaceOrientation) -> Void) -> some View {
        background(InterfaceOrientationReader(onChange: action))
    }
}
