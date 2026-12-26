//
//  PulseRing.swift
//  MyRomanEmpire
//

import SwiftUI

/// A light ring that beats out from behind an emoji twice, like a heartbeat,
/// whenever `trigger` changes, to show the emoji can be tapped. With Reduce
/// Motion it only fades in and out, without growing.
struct PulseRing: View {
    /// The size of the emoji the ring sits behind.
    let emojiSize: CGFloat
    let trigger: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        // Copied out, since the animator's closure can't read the view's
        // properties.
        let doesGrow = !reduceMotion
        return Circle()
            .fill(.tint.opacity(0.3))
            .frame(width: emojiSize * 1.4, height: emojiSize * 1.4)
            .keyframeAnimator(initialValue: Pulse(), trigger: trigger) { ring, pulse in
                ring
                    .opacity(pulse.opacity)
                    .scaleEffect(doesGrow ? pulse.scale : 1)
            } keyframes: { _ in
                // Each beat grows while it fades. The ring jumps back to
                // its starting size between beats while it's invisible.
                KeyframeTrack(\.scale) {
                    MoveKeyframe(0.6)
                    LinearKeyframe(1.3, duration: 0.45, timingCurve: .easeOut)
                    MoveKeyframe(0.6)
                    LinearKeyframe(1.5, duration: 0.65, timingCurve: .easeOut)
                }
                KeyframeTrack(\.opacity) {
                    MoveKeyframe(0)
                    LinearKeyframe(1, duration: 0.1)
                    LinearKeyframe(0, duration: 0.35, timingCurve: .easeIn)
                    LinearKeyframe(1, duration: 0.1)
                    LinearKeyframe(0, duration: 0.55, timingCurve: .easeIn)
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// One moment of `PulseRing`'s beats.
private struct Pulse {
    var scale: CGFloat = 0.6
    var opacity: Double = 0
}

/// Tap the emoji to replay the beats, without waiting on a card.
#Preview {
    @Previewable @State var trigger = false

    Text("🏛️")
        .emojiFont(size: 48)
        .background { PulseRing(emojiSize: 48, trigger: trigger) }
        .onTapGesture { trigger.toggle() }
}
