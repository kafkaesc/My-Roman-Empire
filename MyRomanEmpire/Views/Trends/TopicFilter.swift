//
//  TopicFilter.swift
//  MyRomanEmpire
//

import SwiftUI

/// The Trends page's filter: All, then each topic's emoji, in one row of
/// equal-width buttons. The picked one fills, All with the text color and a
/// topic with its own color.
struct TopicFilter: View {
    let topics: [Topic]
    /// The picked topic, or `nil` for all of them.
    @Binding var selection: Topic?

    @Environment(\.accessibilityDifferentiateWithoutColor) private var isDifferentiateWithoutColorOn
    @ScaledMetric(relativeTo: .title2) private var emojiSize: CGFloat = 22

    var body: some View {
        HStack(spacing: 8) {
            button(for: nil) {
                Text("All")
                    .textFont(.subheadline, weight: .semibold)
                    .foregroundStyle(allLabelColor)
            }
            ForEach(topics) { topic in
                button(for: topic) {
                    Text(topic.emoji)
                        .font(.system(size: emojiSize))
                }
                .accessibilityLabel(topic.name)
            }
        }
        // As tall as the tallest button, which the others stretch to match,
        // so the row stays even at large text sizes.
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 16)
    }

    /// All's label, in the background color on its text-colored fill once
    /// picked.
    private var allLabelColor: Color {
        if selection == nil { return Color(uiColor: .systemBackground) }
        return .primary
    }

    private func button(for topic: Topic?, @ViewBuilder label: () -> some View) -> some View {
        let isSelected = selection == topic
        return Button {
            withAnimation(Motion.reflow) {
                selection = topic
            }
        } label: {
            label()
                .frame(maxWidth: .infinity, minHeight: 44, maxHeight: .infinity)
                .background {
                    // The fill fades in over the gray, so a new pick
                    // crossfades, whatever the two styles are.
                    ZStack {
                        Rectangle()
                            .fill(.fill.tertiary)
                        Rectangle()
                            .fill(selectedFill(for: topic))
                            .opacity(isSelected ? 1 : 0)
                    }
                }
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// The text color for All, or a topic's color. A topic that hasn't been
    /// given a color yet fills like All.
    private func selectedFill(for topic: Topic?) -> Color {
        guard let color = topic?.color else { return .primary }
        return Color(color, isDifferentiateWithoutColorOn: isDifferentiateWithoutColorOn)
    }
}
