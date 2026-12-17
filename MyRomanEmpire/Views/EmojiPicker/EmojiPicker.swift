//
//  EmojiPicker.swift
//  MyRomanEmpire
//

import SwiftUI

/// A glass panel in the middle of the screen for choosing a topic's emoji,
/// like an open folder on the Home Screen. Tapping outside it closes it
/// without changing anything.
///
/// The glass grows out of the card's emoji, which shares `zoomID`, and
/// shrinks back into it when the picker closes.
struct EmojiPicker: View {
    static let zoomID = "emojiPicker"
    /// Always the first row.
    private static let featured = ["🏛️", "🌿", "🪙", "🦅", "🏺", "🤘"]
    /// Stand-in pool for the random row, until the full emoji list is added.
    private static let randomPool = [
        "⚔️", "🛡️", "🍕", "⚽️", "🏀", "🎮", "🎵",
        "📚", "💼", "💰", "❤️", "🐶", "✈️", "🌮",
    ]
    private static let optionSize: CGFloat = 44

    let selection: String
    let namespace: Namespace.ID
    let onSelect: (String) -> Void
    let onDismiss: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Picked once each time the panel opens, then kept while it stays open.
    @State private var randomRow = Array(Self.randomPool.shuffled().prefix(Self.featured.count))
    /// Whether the emoji rows show. They appear once the glass has mostly
    /// grown, and disappear before it shrinks back, so they never float
    /// outside it.
    @State private var areRowsShown = false

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.ultraThinMaterial)
                .ignoresSafeArea()
                .onTapGesture { close(then: onDismiss) }
                .accessibilityHidden(true)

            panel
        }
        .accessibilityAction(.escape) { close(then: onDismiss) }
        .task {
            withAnimation(.easeIn(duration: 0.2).delay(reduceMotion ? 0 : 0.15)) {
                areRowsShown = true
            }
        }
    }

    private var panel: some View {
        VStack(spacing: 12) {
            row(Self.featured)
            row(randomRow)
        }
        .opacity(areRowsShown ? 1 : 0)
        .padding(16)
        // The glass is a separate background so only it grows from the
        // emoji, while the rows keep their size.
        .background {
            Color.clear
                .glassEffect(.regular, in: .rect(cornerRadius: 32))
                .matchedGeometryEffect(id: Self.zoomID, in: namespace)
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityLabel("Choose an emoji")
    }

    private func row(_ options: [String]) -> some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.self) { option in
                Button {
                    close { onSelect(option) }
                } label: {
                    Text(option)
                        .font(.system(size: 32))
                        .frame(width: Self.optionSize, height: Self.optionSize)
                        .background(Circle().fill(option == selection ? Color.accentColor.opacity(0.25) : .clear))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(option == selection ? .isSelected : [])
            }
        }
    }

    /// Hides the rows, then runs `action`, which closes the picker.
    private func close(then action: @escaping () -> Void) {
        guard areRowsShown else { return }
        withAnimation(.easeOut(duration: 0.1)) {
            areRowsShown = false
        } completion: {
            action()
        }
    }
}

#Preview {
    @Previewable @Namespace var namespace

    EmojiPicker(selection: "🏛️", namespace: namespace, onSelect: { _ in }, onDismiss: {})
}
