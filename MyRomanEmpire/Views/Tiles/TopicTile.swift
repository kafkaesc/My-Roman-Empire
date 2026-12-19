//
//  TopicTile.swift
//  MyRomanEmpire
//

import SwiftData
import SwiftUI

/// A tile showing a topic's emoji, name and thought count.
///
/// Tap logs a thought. Long-press enters edit mode, where delete (X) and edit
/// (pencil) buttons slide down into every tile. Tapping a tile in edit mode
/// also opens its editor.
struct TopicTile: View {
    let topic: Topic
    let isEditing: Bool
    /// Shared with the topic's card, so the tile resizes into the card when
    /// editing starts, and back when it ends.
    let namespace: Namespace.ID
    let onLogThought: () -> Void
    let onStartEditing: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.tileDensity) private var density
    @State private var isPressed = false

    var body: some View {
        content
            .gesture(
                // Only a still tap or a still hold counts.
                // Swipes across the tile do nothing.
                TapOrHoldGesture(
                    onPressChanged: { isPressed = $0 },
                    onTap: handleTap,
                    onHold: { if !isEditing { onStartEditing() } }
                )
            )
            // The buttons sit above the tile's gesture,
            // so tapping one never logs a thought.
            .overlay {
                if isEditing {
                    editButtons
                        .transition(Motion.slideFromTop(reduceMotion: reduceMotion))
                }
            }
            .clipShape(.rect)
            .animation(Motion.reveal, value: isEditing)
            .scaleEffect(isPressed ? 0.95 : 1)
            .animation(Motion.press, value: isPressed)
            .sensoryFeedback(.increase, trigger: topic.thoughtCount)
    }

    /// A tile's emoji, name and thought count, stacked. The card that edits
    /// a topic is sized by a hidden copy, so the two are the same height.
    static func label(emoji: String, name: String, count: Int, density: TileDensity) -> some View {
        VStack(spacing: 4) {
            Text(emoji)
                .emojiFont(size: density.emojiSize)
            Text(name)
                .textFont(.headline)
                .lineLimit(2)
                .multilineTextAlignment(.center)
            Text(count, format: .number)
                .textFont(density.countStyle, weight: .bold)
                .monospacedDigit()
                .contentTransition(.numericText(value: Double(count)))
        }
    }

    private var content: some View {
        Self.label(emoji: topic.emoji, name: topic.name, count: topic.thoughtCount, density: density)
        // An AnyHashable, like the card's ID, so the two match.
        .tileFrame(morphID: AnyHashable(topic.persistentModelID), in: namespace)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(isEditing ? "Edits \(topic.name)" : "Logs a thought about \(topic.name)")
        .accessibilityAction { handleTap() }
        .accessibilityActions {
            if isEditing {
                Button("Edit", action: onEdit)
                Button("Delete", action: onDelete)
            } else {
                Button("Edit Topics", action: onStartEditing)
            }
        }
    }

    private var editButtons: some View {
        TileButtonBar {
            TileIconButton("Delete \(topic.name)", systemImage: "xmark.circle.fill", color: .red, action: onDelete)
        } trailing: {
            TileIconButton("Edit \(topic.name)", systemImage: "pencil.circle.fill", color: .accentColor, action: onEdit)
        }
    }

    /// A tap logs a thought, or in edit mode opens the topic's editor.
    private func handleTap() {
        if isEditing {
            onEdit()
        } else {
            onLogThought()
        }
    }
}
