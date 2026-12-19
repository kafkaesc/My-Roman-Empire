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
///
/// A new card grows out of the Add Topic button, and an existing topic's
/// card out of its tile: the card's background shares `morphID` with the
/// background of the view it replaces.
struct TopicEditor: View {
    @Binding var draft: TopicDraft
    var isNameFocused: FocusState<Bool>.Binding
    let namespace: Namespace.ID
    let morphID: AnyHashable
    /// The emoji picker grows out of the emoji, so the emoji is hidden while
    /// the picker is open.
    let isChoosingEmoji: Bool
    /// Whether a new card is shrinking back into the Add Topic button. Its
    /// content fades quickly, so the shrinking box carries the motion.
    let isShrinking: Bool
    let onChooseEmoji: () -> Void
    let onSave: () -> Void
    let onDiscard: () -> Void
    let onDelete: () -> Void

    /// How long the card takes to grow out of the Add Topic button.
    private static let growDuration: Duration = .seconds(Motion.morphDuration)
    /// How long the card stays open before the ring beats behind the emoji.
    private static let pulseDelay: Duration = .seconds(5)

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.tileDensity) private var density
    /// Whether a new card has finished growing out of the Add Topic button.
    @State private var hasLanded = false
    /// Becomes true `pulseDelay` after the card lands, which beats the ring.
    @State private var isPulseDue = false
    /// Whether the emoji has been tapped since the card opened. If so, the
    /// pulse that hints at tapping it isn't needed.
    @State private var hasTappedEmoji = false

    /// A new card shows its content once it lands, and hides it as it
    /// shrinks. An existing topic's card shows it right away, since the tile
    /// it replaces is the same size.
    private var isContentVisible: Bool {
        if isShrinking { return false }
        return !draft.isNew || hasLanded
    }

    var body: some View {
        content
            // Clip only the buttons, so they slide in from the card's top
            // edge. Clipping the whole card would also cut off its
            // background while it grows out of the Add Topic button.
            .overlay {
                ZStack {
                    if isContentVisible {
                        buttons
                            .transition(Motion.slideFromTop(reduceMotion: reduceMotion))
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipShape(.rect)
            }
            .animation(Motion.quickFade, value: isShrinking)
            .task { await land() }
    }

    /// The name a tile would show, to size the card by: the saved name for an
    /// existing topic, so the card matches its tile while the name changes,
    /// or a one-line name for a new topic, like most tiles around it.
    private var sizingName: String {
        draft.topic?.name ?? "Name"
    }

    private var content: some View {
        ZStack {
            // A hidden tile, so the card is as tall as the tile it replaces,
            // or as the tiles around a new one. A card's own content is
            // shorter, having no thought count.
            TopicTile.label(emoji: draft.emoji, name: sizingName, count: 0, density: density)
                .hidden()
            VStack(spacing: 8) {
                emojiButton
                nameField
            }
        }
        // Fades only the content, before the background is added, so the
        // background stays visible while it grows.
        .opacity(isContentVisible ? 1 : 0)
        .tileFrame(morphID: morphID, in: namespace)
    }

    private var emojiButton: some View {
        Button {
            hasTappedEmoji = true
            isNameFocused.wrappedValue = false
            onChooseEmoji()
        } label: {
            Text(draft.emoji)
                .emojiFont(size: density.emojiSize)
                .background { pulseRing }
                .opacity(isChoosingEmoji ? 0 : 1)
        }
        .buttonStyle(.plain)
        // The picker's glass grows out of this spot and shrinks back into it.
        // With Reduce Motion there's nothing to match, so it fades instead.
        .background {
            if !isChoosingEmoji && !reduceMotion {
                Color.clear
                    .matchedGeometryEffect(id: EmojiPicker.zoomID, in: namespace)
            }
        }
        .accessibilityLabel("Emoji, \(draft.emoji)")
        .accessibilityHint("Chooses a different emoji")
    }

    /// A light ring that beats out from behind the emoji twice, like a
    /// heartbeat, a few seconds after the card opens, to show the emoji can
    /// be tapped. It's skipped if the emoji was tapped first. With Reduce
    /// Motion it only fades in and out, without growing.
    private var pulseRing: some View {
        // The animator's closure can't read the environment directly.
        let doesGrow = !reduceMotion
        return Circle()
            .fill(.tint.opacity(0.3))
            .frame(
                width: density.emojiSize * 1.4,
                height: density.emojiSize * 1.4
            )
            .keyframeAnimator(initialValue: Pulse(), trigger: isPulseDue) { ring, pulse in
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

    /// Wraps to two lines like the name on a tile. A field that wraps types a
    /// new line on Return instead of submitting, so Return is handled in
    /// `handleNameChange(from:to:)`.
    private var nameField: some View {
        TextField("Name", text: $draft.name, axis: .vertical)
            .textFont(.headline)
            .lineLimit(1...2)
            .multilineTextAlignment(.center)
            .textInputAutocapitalization(.words)
            .submitLabel(.done)
            .padding(.vertical, 6)
            .padding(.horizontal, 10)
            .background(.fill.secondary, in: .rect)
            .focused(isNameFocused)
            .onChange(of: draft.name) { oldName, newName in
                handleNameChange(from: oldName, to: newName)
            }
    }

    /// The same positions as the delete and edit buttons on a tile in edit mode.
    private var buttons: some View {
        TileButtonBar {
            if draft.isNew {
                TileIconButton("Cancel", systemImage: "xmark.circle.fill", color: .gray, action: onDiscard)
            } else {
                TileIconButton(
                    "Delete \(draft.topic?.name ?? "topic")",
                    systemImage: "xmark.circle.fill",
                    color: .red,
                    action: onDelete
                )
            }
        } trailing: {
            TileIconButton("Save", systemImage: "checkmark.circle.fill", color: .accentColor, action: onSave)
                .opacity(draft.canSave ? 1 : 0.4)
                .disabled(!draft.canSave)
        }
    }

    /// Raises the keyboard right away, so the tiles lift to make room while
    /// the card is still growing, all in one motion. A new card shows its
    /// content once it has grown.
    private func land() async {
        isNameFocused.wrappedValue = true
        if draft.isNew && !reduceMotion {
            try? await Task.sleep(for: Self.growDuration)
            guard !Task.isCancelled else { return }
        }
        withAnimation(Motion.reveal) {
            hasLanded = true
        }
        // Closing the card cancels this task, so a closed card never pulses.
        // A pulse already under way when the emoji is tapped is hidden with
        // the emoji while the picker is open.
        try? await Task.sleep(for: Self.pulseDelay)
        guard !Task.isCancelled, !hasTappedEmoji else { return }
        isPulseDue = true
    }

    /// Saves on Return, or hides the keyboard if there's nothing to save, and
    /// otherwise keeps the name on one line and within the length limit. See
    /// `TopicDraft.nameEdit(from:to:)`.
    private func handleNameChange(from oldName: String, to newName: String) {
        switch TopicDraft.nameEdit(from: oldName, to: newName) {
        case .returnKey:
            draft.name = oldName
            if draft.canSave {
                onSave()
            } else {
                isNameFocused.wrappedValue = false
            }
        case .text(let name):
            // Only when it changed, so typing sets the name once, not twice.
            if name != newName { draft.name = name }
        }
    }
}

/// One moment of `TopicEditor`'s pulse ring.
private struct Pulse {
    var scale: CGFloat = 0.6
    var opacity: Double = 0
}

#Preview {
    @Previewable @State var draft = TopicDraft()
    @Previewable @FocusState var isNameFocused: Bool
    @Previewable @Namespace var namespace

    TopicEditor(
        draft: $draft,
        isNameFocused: $isNameFocused,
        namespace: namespace,
        morphID: "preview",
        isChoosingEmoji: false,
        isShrinking: false,
        onChooseEmoji: {},
        onSave: {},
        onDiscard: {},
        onDelete: {}
    )
}
