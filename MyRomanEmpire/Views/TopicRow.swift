//
//  TopicRow.swift
//  MyRomanEmpire
//

import SwiftUI

/// A tile showing a topic's emoji, name and count.
///
/// Tap logs a thought. Long-press enters edit mode, where delete (X) and edit
/// (pencil) buttons slide down into every tile. Tapping a tile in edit mode
/// also opens the editor.
struct TopicRow: View {
    let topic: Topic
    let isEditing: Bool
    let onTap: () -> Void
    let onLongPress: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    private static let tileWidth: CGFloat = 260
    private static let cornerRadius: CGFloat = 24
    private static let buttonSize: CGFloat = 44
    private static let buttonInset: CGFloat = 8

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var isPressed = false

    /// Landscape iPhone is short, so tiles shrink to fit a 2 × 2 grid on screen.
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
            .clipShape(.rect(cornerRadius: Self.cornerRadius))
            .animation(.smooth(duration: 0.35), value: isEditing)
            .scaleEffect(isPressed ? 0.95 : 1)
            .animation(.snappy(duration: 0.15), value: isPressed)
            .sensoryFeedback(.increase, trigger: topic.count)
    }

    private var content: some View {
        VStack(spacing: 4) {
            Text(topic.emoji)
                .font(.system(size: isCompact ? 34 : 48))
            Text(topic.name)
                .font(.headline)
                .lineLimit(2)
                .multilineTextAlignment(.center)
            Text(topic.count, format: .number)
                .font((isCompact ? Font.title2 : .title).bold().monospacedDigit())
                .contentTransition(.numericText(value: Double(topic.count)))
        }
        // Leave room on both sides for the edit-mode buttons.
        .frame(maxWidth: Self.tileWidth - 2 * (Self.buttonSize + Self.buttonInset * 2))
        .frame(width: Self.tileWidth)
        // Stretch to the height offered, so tiles side by side in a grid row
        // match the tallest. With no height offered it keeps its natural size.
        .frame(maxHeight: .infinity)
        .padding(.vertical, isCompact ? 10 : 16)
        .background(.fill.tertiary, in: .rect(cornerRadius: Self.cornerRadius))
        .contentShape(.rect(cornerRadius: Self.cornerRadius))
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
            iconButton("xmark.circle.fill", color: .red, label: "Delete \(topic.name)", action: onDelete)
            Spacer()
            iconButton("pencil.circle.fill", color: .accentColor, label: "Edit \(topic.name)", action: onEdit)
        }
        .padding(.horizontal, Self.buttonInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func iconButton(_ systemImage: String, color: Color, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.title)
                .symbolRenderingMode(.palette)
                .foregroundStyle(.white, color)
                .frame(width: Self.buttonSize, height: Self.buttonSize)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}
