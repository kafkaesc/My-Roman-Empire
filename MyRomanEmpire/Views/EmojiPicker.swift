//
//  EmojiPicker.swift
//  MyRomanEmpire
//

import SwiftUI

/// A glass panel in the middle of the screen for choosing a topic's emoji,
/// like an open folder on the Home Screen. Tapping outside it closes it
/// without changing anything.
struct EmojiPicker: View {
    /// Always the first row.
    static let featured = ["🏛️", "🌿", "🪙", "🦅", "🏺", "🤘"]
    /// Stand-in pool for the random row, until the full emoji list is added.
    private static let randomPool = [
        "⚔️", "🛡️", "🍕", "⚽️", "🏀", "🎮", "🎵",
        "📚", "💼", "💰", "❤️", "🐶", "✈️", "🌮",
    ]
    private static let optionSize: CGFloat = 44

    let selection: String
    let onSelect: (String) -> Void
    let onDismiss: () -> Void

    /// Picked once each time the panel opens, then kept while it stays open.
    @State private var randomRow = Array(Self.randomPool.shuffled().prefix(Self.featured.count))

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.ultraThinMaterial)
                .ignoresSafeArea()
                .onTapGesture(perform: onDismiss)
                .accessibilityHidden(true)

            panel
        }
        .accessibilityAction(.escape, onDismiss)
    }

    private var panel: some View {
        VStack(spacing: 12) {
            row(Self.featured)
            row(randomRow)
        }
        .padding(16)
        .glassEffect(.regular, in: .rect(cornerRadius: 32))
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityLabel("Choose an emoji")
    }

    private func row(_ options: [String]) -> some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.self) { option in
                Button {
                    onSelect(option)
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
}

#Preview {
    EmojiPicker(selection: "🏛️", onSelect: { _ in }, onDismiss: {})
}
