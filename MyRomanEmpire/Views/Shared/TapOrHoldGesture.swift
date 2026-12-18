//
//  TapOrHoldGesture.swift
//  MyRomanEmpire
//

import SwiftUI
import UIKit

/// A gesture that reports either a tap or a hold, and nothing for swipes.
///
/// A tap is a single finger lifted before `holdDuration` without moving more
/// than `allowableMovement` points. A hold is a finger kept still for
/// `holdDuration` or longer. Moving further than that or adding a second
/// finger fails the gesture.
struct TapOrHoldGesture: UIGestureRecognizerRepresentable {
    var holdDuration: TimeInterval = 0.5
    var allowableMovement: CGFloat = 10
    let onPressChanged: (Bool) -> Void
    let onTap: () -> Void
    let onHold: () -> Void

    func makeUIGestureRecognizer(context: Context) -> Recognizer {
        let recognizer = Recognizer()
        configure(recognizer)
        return recognizer
    }

    func updateUIGestureRecognizer(_ recognizer: Recognizer, context: Context) {
        configure(recognizer)
    }

    func handleUIGestureRecognizerAction(_ recognizer: Recognizer, context: Context) {
        guard recognizer.state == .ended else { return }
        switch recognizer.outcome {
        case .tap: onTap()
        case .hold: onHold()
        case nil: break
        }
    }

    private func configure(_ recognizer: Recognizer) {
        recognizer.holdDuration = holdDuration
        recognizer.allowableMovement = allowableMovement
        recognizer.onPressChanged = onPressChanged
    }

    /// Recognizes the touch sequence for `TapOrHoldGesture`.
    final class Recognizer: UIGestureRecognizer {
        enum Outcome { case tap, hold }

        var holdDuration: TimeInterval = 0.5
        var allowableMovement: CGFloat = 10
        var onPressChanged: ((Bool) -> Void)?
        private(set) var outcome: Outcome?

        private var startLocation: CGPoint = .zero
        private var holdTask: Task<Void, Never>?
        private var isPressing = false {
            didSet { if isPressing != oldValue { onPressChanged?(isPressing) } }
        }

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
            super.touchesBegan(touches, with: event)
            guard numberOfTouches == 1, let touch = touches.first else {
                fail()
                return
            }
            startLocation = touch.location(in: nil)
            isPressing = true
            let duration = holdDuration
            holdTask = Task { [weak self] in
                try? await Task.sleep(for: .seconds(duration))
                guard !Task.isCancelled else { return }
                self?.holdElapsed()
            }
        }

        override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
            super.touchesMoved(touches, with: event)
            guard let touch = touches.first else { return }
            let location = touch.location(in: nil)
            let distance = hypot(location.x - startLocation.x, location.y - startLocation.y)
            if distance > allowableMovement { fail() }
        }

        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
            super.touchesEnded(touches, with: event)
            guard state == .possible else { return }
            finish(with: .tap)
        }

        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
            super.touchesCancelled(touches, with: event)
            fail()
        }

        override func reset() {
            super.reset()
            holdTask?.cancel()
            holdTask = nil
            outcome = nil
            isPressing = false
        }

        private func holdElapsed() {
            guard state == .possible else { return }
            finish(with: .hold)
        }

        private func finish(with outcome: Outcome) {
            holdTask?.cancel()
            isPressing = false
            self.outcome = outcome
            state = .ended
        }

        private func fail() {
            holdTask?.cancel()
            isPressing = false
            if state == .possible { state = .failed }
        }
    }
}
