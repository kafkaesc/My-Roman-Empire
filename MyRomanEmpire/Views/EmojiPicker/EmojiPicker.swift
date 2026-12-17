//
//  EmojiPicker.swift
//  MyRomanEmpire
//

import SwiftUI

/// A glass panel in the middle of the screen for choosing a topic's emoji,
/// like an open folder on the Home Screen. Tapping outside it closes it
/// without changing anything.
///
/// It suggests two rows of emoji: a fixed row, then a random one. Searching
/// shows matches in their place, found by name and keyword like the iOS
/// emoji keyboard, or exactly the emoji typed from the emoji keyboard.
///
/// The glass grows out of the card's emoji, which shares `zoomID`, and
/// shrinks back into it when the picker closes.
struct EmojiPicker: View {
    static let zoomID = "emojiPicker"
    /// Always the first row.
    private static let featured = ["🏛️", "🌿", "🪙", "🦅", "🏺", "🤘"]
    private static let columns = featured.count
    private static let optionSize: CGFloat = 44
    private static let optionSpacing: CGFloat = 4
    private static let rowSpacing: CGFloat = 12
    private static let optionsWidth = optionSize * CGFloat(columns) + optionSpacing * CGFloat(columns - 1)
    /// The height of the two suggested rows. Search results scroll in the
    /// same space, so the panel keeps its size while typing.
    private static let optionsHeight = optionSize * 2 + rowSpacing

    let selection: String
    let namespace: Namespace.ID
    let onSelect: (String) -> Void
    let onDismiss: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Picked once each time the panel opens, then kept while it stays open.
    @State private var randomRow = EmojiCatalog.bundled.randomSuggestions(
        count: Self.columns,
        excluding: Set(Self.featured)
    )
    /// Whether the panel's contents show. They appear once the glass has
    /// mostly grown, and disappear before it shrinks back, so they never
    /// float outside it.
    @State private var areRowsShown = false
    @State private var query = ""
    @FocusState private var isSearchFocused: Bool

    private var isSearching: Bool {
        !query.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        // The panel stays centered in the space above the keyboard while
        // searching, since only the backdrop ignores the keyboard.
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
        VStack(spacing: Self.rowSpacing) {
            searchField
            options
                .frame(width: Self.optionsWidth, height: Self.optionsHeight)
        }
        .opacity(areRowsShown ? 1 : 0)
        .padding(16)
        // The glass is a separate background so only it grows from the
        // emoji, while the contents keep their size.
        .background {
            Color.clear
                .glassEffect(.regular, in: .rect(cornerRadius: 32))
                .matchedGeometryEffect(id: Self.zoomID, in: namespace)
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityLabel("Choose an emoji")
    }

    private var searchField: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField("Search Emoji", text: $query)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .focused($isSearchFocused)
            if !query.isEmpty {
                Button("Clear Search", systemImage: "xmark.circle.fill") {
                    query = ""
                }
                .labelStyle(.iconOnly)
                .foregroundStyle(.secondary)
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 10)
        .frame(width: Self.optionsWidth)
        .background(.fill.secondary, in: .capsule)
    }

    @ViewBuilder
    private var options: some View {
        if isSearching {
            results(EmojiCatalog.bundled.search(query))
        } else {
            VStack(spacing: Self.rowSpacing) {
                row(Self.featured)
                row(randomRow)
            }
        }
    }

    private func row(_ options: [String]) -> some View {
        HStack(spacing: Self.optionSpacing) {
            ForEach(options, id: \.self, content: optionButton)
        }
    }

    @ViewBuilder
    private func results(_ matches: [String]) -> some View {
        if matches.isEmpty {
            Text("No Emoji Found")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVGrid(
                    columns: Array(repeating: GridItem(.fixed(Self.optionSize), spacing: Self.optionSpacing), count: Self.columns),
                    spacing: Self.optionSpacing
                ) {
                    ForEach(matches, id: \.self, content: optionButton)
                }
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    private func optionButton(_ option: String) -> some View {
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

    /// Hides the keyboard and the panel's contents, then runs `action`,
    /// which closes the picker. The keyboard goes first so it's down before
    /// the screen behind the picker comes back.
    private func close(then action: @escaping () -> Void) {
        guard areRowsShown else { return }
        isSearchFocused = false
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
