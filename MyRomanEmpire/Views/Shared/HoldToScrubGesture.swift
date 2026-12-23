//
//  HoldToScrubGesture.swift
//  MyRomanEmpire
//

import SwiftUI
import UIKit

/// A gesture for scrubbing a chart: hold a finger still, then slide it.
///
/// It reports the finger's location once it has been held for `holdDuration`,
/// and again as it slides, until it lifts. Moving more than
/// `allowableMovement` points before then, or adding a second finger, fails
/// the gesture, so a quick swipe still scrolls or changes pages.
struct HoldToScrubGesture: UIGestureRecognizerRepresentable {
    var holdDuration: TimeInterval = 0.35
    var allowableMovement: CGFloat = 10
    let onChanged: (CGPoint) -> Void
    let onEnded: () -> Void

    func makeUIGestureRecognizer(context: Context) -> Recognizer {
        let recognizer = Recognizer()
        configure(recognizer)
        return recognizer
    }

    func updateUIGestureRecognizer(_ recognizer: Recognizer, context: Context) {
        configure(recognizer)
    }

    func handleUIGestureRecognizerAction(_ recognizer: Recognizer, context: Context) {
        switch recognizer.state {
        case .began, .changed: onChanged(context.converter.localLocation)
        case .ended, .cancelled: onEnded()
        default: break
        }
    }

    private func configure(_ recognizer: Recognizer) {
        recognizer.holdDuration = holdDuration
        recognizer.allowableMovement = allowableMovement
    }

    /// Recognizes the touch sequence for `HoldToScrubGesture`.
    final class Recognizer: UIGestureRecognizer {
        var holdDuration: TimeInterval = 0.35
        var allowableMovement: CGFloat = 10

        private var startLocation: CGPoint = .zero
        private var holdTask: Task<Void, Never>?

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
            super.touchesBegan(touches, with: event)
            guard numberOfTouches == 1, let touch = touches.first else {
                fail()
                return
            }
            startLocation = touch.location(in: nil)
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
            switch state {
            case .possible:
                let location = touch.location(in: nil)
                let distance = hypot(location.x - startLocation.x, location.y - startLocation.y)
                if distance > allowableMovement { fail() }
            case .began, .changed:
                state = .changed
            default:
                break
            }
        }

        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
            super.touchesEnded(touches, with: event)
            finish(as: .ended)
        }

        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
            super.touchesCancelled(touches, with: event)
            finish(as: .cancelled)
        }

        override func reset() {
            super.reset()
            holdTask?.cancel()
            holdTask = nil
        }

        private func holdElapsed() {
            guard state == .possible else { return }
            state = .began
        }

        /// Ends a scrub that has begun, or fails a hold that hasn't.
        private func finish(as endState: UIGestureRecognizer.State) {
            holdTask?.cancel()
            switch state {
            case .began, .changed: state = endState
            default: fail()
            }
        }

        /// Fails the gesture if the hold hasn't finished; a scrub that has
        /// begun carries on.
        private func fail() {
            holdTask?.cancel()
            if state == .possible { state = .failed }
        }
    }
}
