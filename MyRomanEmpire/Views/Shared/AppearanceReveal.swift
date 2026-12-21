//
//  AppearanceReveal.swift
//  MyRomanEmpire
//

import SwiftUI
import UIKit

/// Changes the window's appearance whenever `appearance` changes, with the
/// new look spreading out in a circle from this view, as if poured from it.
///
/// A snapshot of the old look covers the window while the new one is set
/// underneath, then a hole in the snapshot grows from this view to the
/// farthest corner. The app under it is live, so taps go through.
private struct AppearanceReveal: UIViewRepresentable {
    let appearance: Appearance
    /// Whether a reveal is under way, from when it starts until the new look
    /// covers the screen.
    @Binding var isRevealing: Bool

    func makeUIView(context: Context) -> SourceView {
        SourceView(appearance: appearance)
    }

    func updateUIView(_ view: SourceView, context: Context) {
        view.onRevealingChange = { isRevealing = $0 }
        view.change(to: appearance)
    }

    /// An invisible view the circle grows from.
    final class SourceView: UIView {
        /// Called with `true` when a reveal starts and `false` when it's done.
        var onRevealingChange: ((Bool) -> Void)?
        private var appearance: Appearance
        /// The old look, frozen, while the new one shows through it.
        private weak var cover: UIView?

        init(appearance: Appearance) {
            self.appearance = appearance
            super.init(frame: .zero)
            isUserInteractionEnabled = false
        }

        required init?(coder: NSCoder) { nil }

        func change(to newAppearance: Appearance) {
            guard newAppearance != appearance else { return }
            appearance = newAppearance
            guard let window else { return }
            // Settings waits for a reveal to finish before taking another
            // choice, but if one is still under way, it ends at once, so the
            // next one starts from what's on screen.
            cover?.removeFromSuperview()

            let oldStyle = window.traitCollection.userInterfaceStyle
            let cover = window.snapshotView(afterScreenUpdates: false)
            window.overrideUserInterfaceStyle = newAppearance.interfaceStyle
            // Nothing to reveal when the look stays the same, as when choosing
            // System while the system matches.
            guard let cover, window.traitCollection.userInterfaceStyle != oldStyle else { return }

            cover.isUserInteractionEnabled = false
            window.addSubview(cover)
            self.cover = cover
            // Reported a moment later, since this runs while SwiftUI is
            // updating views, when its state can't change.
            Task { @MainActor [onRevealingChange] in onRevealingChange?(true) }
            if UIAccessibility.isReduceMotionEnabled {
                fade(cover)
            } else {
                reveal(under: cover, in: window)
            }
        }

        /// Fades `cover` out and removes it, in place of the growing circle.
        private func fade(_ cover: UIView) {
            UIView.animate(withDuration: Motion.appearanceFadeDuration) {
                cover.alpha = 0
            } completion: { _ in
                self.remove(cover)
            }
        }

        /// Takes `cover` away once the new look shows in full, and reports
        /// the reveal done.
        private func remove(_ cover: UIView) {
            cover.removeFromSuperview()
            // A reveal ended early still finishes here later, after a newer
            // one has started, so only the newest reports that it's done.
            guard cover === self.cover else { return }
            onRevealingChange?(false)
        }

        /// Grows a hole in `cover` from this view's circle to the farthest
        /// corner of the window, then removes it.
        private func reveal(under cover: UIView, in window: UIWindow) {
            let source = convert(bounds, to: window)
            let center = CGPoint(x: source.midX, y: source.midY)
            // Starting at the source's size, so it seems to grow out of it.
            let startRadius = min(source.width, source.height) / 2
            let area = window.bounds
            let corners = [
                CGPoint(x: area.minX, y: area.minY), CGPoint(x: area.maxX, y: area.minY),
                CGPoint(x: area.minX, y: area.maxY), CGPoint(x: area.maxX, y: area.maxY),
            ]
            let endRadius = corners.map { hypot($0.x - center.x, $0.y - center.y) }.max() ?? 0

            // The whole window with a circle cut out of it, since even-odd
            // filling leaves the overlap out of the mask.
            func holePath(radius: CGFloat) -> CGPath {
                let circle = CGRect(origin: center, size: .zero).insetBy(dx: -radius, dy: -radius)
                let path = UIBezierPath(rect: area)
                path.append(UIBezierPath(ovalIn: circle))
                return path.cgPath
            }

            let mask = CAShapeLayer()
            mask.fillRule = .evenOdd
            mask.path = holePath(radius: endRadius)
            cover.layer.mask = mask

            CATransaction.begin()
            CATransaction.setCompletionBlock { self.remove(cover) }
            let growth = CABasicAnimation(keyPath: "path")
            growth.fromValue = holePath(radius: startRadius)
            growth.toValue = holePath(radius: endRadius)
            growth.duration = Motion.appearanceRevealDuration
            // Fast first, so the circle passes the status bar, which iOS
            // switches at once, before its mismatch shows.
            growth.timingFunction = CAMediaTimingFunction(name: .easeOut)
            mask.add(growth, forKey: "reveal")
            CATransaction.commit()
        }
    }
}

extension View {
    /// Changes the window to `appearance` whenever it changes, revealing the
    /// new look in a circle spreading from this view. With Reduce Motion,
    /// the old look fades away instead. `isRevealing` is true from when a
    /// reveal starts until it's done.
    func revealsAppearance(_ appearance: Appearance, isRevealing: Binding<Bool>) -> some View {
        background(AppearanceReveal(appearance: appearance, isRevealing: isRevealing))
    }
}
