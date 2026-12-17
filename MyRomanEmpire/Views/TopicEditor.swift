//
//  TopicEditor.swift
//  MyRomanEmpire
//

import SwiftUI

/// The card a topic's tile turns into while it's created or edited, in the
/// same place and at the same size as the tile.
///
/// Tapping the emoji opens the emoji picker. ✓ or Return saves. The X
/// discards a new topic (gray) or asks to delete an existing one (red).
struct TopicEditor: View {
    @Binding var draft: TopicDraft
    var isNameFocused: FocusState<Bool>.Binding
    let onChooseEmoji: () -> Void
    let onSave: () -> Void
    let onDiscard: () -> Void
    let onDelete: () -> Void

    @Environment(\.verticalSizeClass) private var verticalSizeClass

    private var isCompact: Bool { verticalSizeClass == .compact }

    var body: some View {
        content
            .overlay { buttons }
            .onAppear { isNameFocused.wrappedValue = true }
    }

    private var content: some View {
        VStack(spacing: 8) {
            Button {
                isNameFocused.wrappedValue = false
                onChooseEmoji()
            } label: {
                Text(draft.emoji)
                    .font(.system(size: TileStyle.emojiSize(isCompact: isCompact)))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Emoji, \(draft.emoji)")
            .accessibilityHint("Chooses a different emoji")

            // Wraps to two lines like the name on a tile. A field that wraps
            // types a new line on Return instead of submitting, so Return is
            // handled in onChange.
            TextField("Name", text: $draft.name, axis: .vertical)
                .font(.headline)
                .lineLimit(1...2)
                .multilineTextAlignment(.center)
                .textInputAutocapitalization(.words)
                .submitLabel(.done)
                .padding(.vertical, 6)
                .padding(.horizontal, 10)
                .background(.fill.secondary, in: .rect(cornerRadius: 12))
                .focused(isNameFocused)
                .onChange(of: draft.name) { _, newValue in
                    handleNameChange(newValue)
                }
        }
        .frame(maxWidth: TileStyle.contentWidth)
        .frame(width: TileStyle.width)
        // Match the height of the tiles beside it in a grid row.
        .frame(maxHeight: .infinity)
        .padding(.vertical, TileStyle.verticalPadding(isCompact: isCompact))
        .background(.fill.tertiary, in: .rect(cornerRadius: TileStyle.cornerRadius))
    }

    /// Treats Return as save, and keeps the name within the length limit.
    private func handleNameChange(_ newValue: String) {
        if newValue.contains(where: \.isNewline) {
            draft.name = newValue.filter { !$0.isNewline }
            if draft.canSave {
                onSave()
            } else {
                isNameFocused.wrappedValue = false
            }
        } else if newValue.count > TopicDraft.nameLimit {
            draft.name = String(newValue.prefix(TopicDraft.nameLimit))
        }
    }

    /// The same positions as the delete and edit buttons on a tile in edit mode.
    private var buttons: some View {
        HStack {
            if draft.isNew {
                TileIconButton(systemImage: "xmark.circle.fill", color: .gray, label: "Cancel", action: onDiscard)
            } else {
                TileIconButton(
                    systemImage: "xmark.circle.fill",
                    color: .red,
                    label: "Delete \(draft.topic?.name ?? "topic")",
                    action: onDelete
                )
            }
            Spacer()
            TileIconButton(systemImage: "checkmark.circle.fill", color: .accentColor, label: "Save", action: onSave)
                .opacity(draft.canSave ? 1 : 0.4)
                .disabled(!draft.canSave)
        }
        .padding(.horizontal, TileStyle.buttonInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    @Previewable @State var draft = TopicDraft()
    @Previewable @FocusState var isNameFocused: Bool

    TopicEditor(
        draft: $draft,
        isNameFocused: $isNameFocused,
        onChooseEmoji: {},
        onSave: {},
        onDiscard: {},
        onDelete: {}
    )
}
