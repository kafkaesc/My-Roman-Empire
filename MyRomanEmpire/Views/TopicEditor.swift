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
    let onChooseEmoji: () -> Void
    let onSave: () -> Void
    let onDiscard: () -> Void
    let onDelete: () -> Void

    /// About how long the card takes to grow out of the Add Topic button.
    private static let growDuration: Duration = .milliseconds(300)
    /// How long the card stays open before the ring beats behind the emoji.
    private static let pulseDelay: Duration = .seconds(5)

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    /// Whether a new card has started growing out of the Add Topic button.
    @State private var hasStartedGrowing = false
    /// Whether a new card has finished growing out of the Add Topic button.
    @State private var hasLanded = false
    /// Becomes true `pulseDelay` after the card lands, which beats the ring.
    @State private var isPulseDue = false
    /// Whether the emoji has been tapped since the card opened. If so, the
    /// pulse that hints at tapping it isn't needed.
    @State private var hasTappedEmoji = false

    private var isCompact: Bool { verticalSizeClass == .compact }

    /// A new card starts out the Add Topic button's color and fades to its
    /// own as it grows, so the button looks like it becomes the card.
    private var hasButtonColor: Bool { draft.isNew && !reduceMotion && !hasStartedGrowing }

    /// A new card shows its content once it lands. An existing topic's card
    /// shows it right away, since the tile it replaces is the same size.
    private var isContentVisible: Bool { !draft.isNew || hasLanded }

    var body: some View {
        content
            // Clip only the buttons, so they slide in from the card's top
            // edge. Clipping the whole card would also cut off its
            // background while it grows from the Add Topic button.
            .overlay {
                ZStack {
                    if isContentVisible {
                        buttons
                            .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipShape(.rect(cornerRadius: TileStyle.cornerRadius))
            }
            .task { await land() }
    }

    private var content: some View {
        VStack(spacing: 8) {
            emojiButton
            nameField
        }
        // Fades only the content, before the background is added, so the
        // background stays visible while it grows.
        .opacity(isContentVisible ? 1 : 0)
        .frame(maxWidth: TileStyle.contentWidth)
        .frame(width: TileStyle.width)
        // Match the height of the tiles beside it in a grid row.
        .frame(maxHeight: .infinity)
        .padding(.vertical, TileStyle.verticalPadding(isCompact: isCompact))
        .background {
            RoundedRectangle(cornerRadius: TileStyle.cornerRadius)
                .fill(.fill.tertiary)
                .overlay {
                    RoundedRectangle(cornerRadius: TileStyle.cornerRadius)
                        .fill(.tint)
                        .opacity(hasButtonColor ? 1 : 0)
                }
                .matchedGeometryEffect(id: morphID, in: namespace)
        }
    }

    private var emojiButton: some View {
        Button {
            hasTappedEmoji = true
            isNameFocused.wrappedValue = false
            onChooseEmoji()
        } label: {
            Text(draft.emoji)
                .font(.system(size: TileStyle.emojiSize(isCompact: isCompact)))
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
                width: TileStyle.emojiSize(isCompact: isCompact) * 1.4,
                height: TileStyle.emojiSize(isCompact: isCompact) * 1.4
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
    /// `handleNameChange(_:)`.
    private var nameField: some View {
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

    /// Raises the keyboard right away, so the tiles lift to make room while
    /// the card is still growing, all in one motion. A new card fades from
    /// the button's color as it grows, and shows its content once it has grown.
    private func land() async {
        isNameFocused.wrappedValue = true
        withAnimation(.easeInOut(duration: 0.3)) {
            hasStartedGrowing = true
        }
        if draft.isNew && !reduceMotion {
            try? await Task.sleep(for: Self.growDuration)
            guard !Task.isCancelled else { return }
        }
        withAnimation(.smooth(duration: 0.35)) {
            hasLanded = true
        }
        // Closing the card cancels this task, so a closed card never pulses.
        // A pulse already under way when the emoji is tapped is hidden with
        // the emoji while the picker is open.
        try? await Task.sleep(for: Self.pulseDelay)
        guard !Task.isCancelled, !hasTappedEmoji else { return }
        isPulseDue = true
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
        onChooseEmoji: {},
        onSave: {},
        onDiscard: {},
        onDelete: {}
    )
}
