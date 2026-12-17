//
//  TopicRow.swift
//  MyRomanEmpire
//

import SwiftData
import SwiftUI

/// A tile showing a topic's emoji, name and count.
///
/// Tap logs a thought. Long-press enters edit mode, where delete (X) and edit
/// (pencil) buttons slide down into every tile. Tapping a tile in edit mode
/// also opens the editor.
struct TopicRow: View {
    let topic: Topic
    let isEditing: Bool
    /// Shared with the topic's card, so the tile resizes into the card when
    /// editing starts, and back when it ends.
    let namespace: Namespace.ID
    let onTap: () -> Void
    let onLongPress: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var isPressed = false

    private var isCompact: Bool { verticalSizeClass == .compact }

    var body: some View {
        content
            .gesture(
                // Only a still tap or a still hold counts.
                // Swipes across the tile do nothing.
                TapOrHoldGesture(
                    onPressChanged: { isPressed = $0 },
                    onTap: onTap,
                    onHold: { if !isEditing { onLongPress() } }
                )
            )
            // The buttons sit above the tile's gesture,
            // so tapping one never logs a thought.
            .overlay {
                if isEditing {
                    editButtons
                        .transition(
                            reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity)
                        )
                }
            }
            .clipShape(.rect(cornerRadius: TileStyle.cornerRadius))
            .animation(.smooth(duration: 0.35), value: isEditing)
            .scaleEffect(isPressed ? 0.95 : 1)
            .animation(.snappy(duration: 0.15), value: isPressed)
            .sensoryFeedback(.increase, trigger: topic.count)
    }

    private var content: some View {
        VStack(spacing: 4) {
            Text(topic.emoji)
                .font(.system(size: TileStyle.emojiSize(isCompact: isCompact)))
            Text(topic.name)
                .font(.headline)
                .lineLimit(2)
                .multilineTextAlignment(.center)
            Text(topic.count, format: .number)
                .font((isCompact ? Font.title2 : .title).bold().monospacedDigit())
                .contentTransition(.numericText(value: Double(topic.count)))
        }
        // Leave room on both sides for the edit-mode buttons.
        .frame(maxWidth: TileStyle.contentWidth)
        .frame(width: TileStyle.width)
        // Stretch to the height offered, so tiles side by side in a grid row
        // match the tallest. With no height offered it keeps its natural size.
        .frame(maxHeight: .infinity)
        .padding(.vertical, TileStyle.verticalPadding(isCompact: isCompact))
        .background {
            RoundedRectangle(cornerRadius: TileStyle.cornerRadius)
                .fill(.fill.tertiary)
                // An AnyHashable, like the card's ID, so the two match.
                .matchedGeometryEffect(id: AnyHashable(topic.persistentModelID), in: namespace)
        }
        .contentShape(.rect(cornerRadius: TileStyle.cornerRadius))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(isEditing ? "Edits \(topic.name)" : "Logs a thought about \(topic.name)")
        .accessibilityAction { onTap() }
        .accessibilityActions {
            if isEditing {
                Button("Edit", action: onEdit)
                Button("Delete", action: onDelete)
            } else {
                Button("Edit Topics", action: onLongPress)
            }
        }
    }

    /// Fills the tile so `.move(edge: .top)` starts the buttons just above it,
    /// and centers them vertically once they land.
    private var editButtons: some View {
        HStack {
            TileIconButton(systemImage: "xmark.circle.fill", color: .red, label: "Delete \(topic.name)", action: onDelete)
            Spacer()
            TileIconButton(systemImage: "pencil.circle.fill", color: .accentColor, label: "Edit \(topic.name)", action: onEdit)
        }
        .padding(.horizontal, TileStyle.buttonInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
