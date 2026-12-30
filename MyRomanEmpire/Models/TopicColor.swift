//
//  TopicColor.swift
//  MyRomanEmpire
//

import SwiftUI

/// A topic's color in Trends: one of four Roman pigments, one per topic.
///
/// A topic keeps its color as others are added and deleted, so a color always
/// means the same topic. Any two pigments stay apart for people with color
/// blindness. For Differentiate Without Color, each has a partner set further
/// apart, and a pattern of its own.
///
/// The colors are in the asset catalog's Topic Colors folder, each with a
/// light and a dark version.
nonisolated enum TopicColor: Int, CaseIterable {
    // Saved with each topic by raw value, so the order can't change.

    /// Dye from sea snails, worn by emperors.
    case tyrianPurple
    /// The costly red the Romans mined in Spain.
    case cinnabar
    /// The first man-made pigment, all over Roman wall paintings.
    case egyptianBlue
    /// Green made by exposing copper to vinegar.
    case verdigris

    /// How a topic's marks are filled with Differentiate Without Color on, so
    /// topics aren't told apart by color alone.
    enum Pattern {
        case solid
        /// Lines at 45°, like /.
        case risingLines
        case dots
        /// Lines at 135°, like \.
        case fallingLines
    }

    var pattern: Pattern {
        switch self {
        case .tyrianPurple: .solid
        case .cinnabar: .risingLines
        case .egyptianBlue: .dots
        case .verdigris: .fallingLines
        }
    }

    /// The first color, in order, that isn't in `taken`, or `nil` when all
    /// four are.
    static func firstFree(excluding taken: Set<TopicColor>) -> TopicColor? {
        allCases.first { !taken.contains($0) }
    }
}

extension Color {
    /// A topic's color: its pigment, or with Differentiate Without Color on,
    /// the pigment's partner.
    init(_ topicColor: TopicColor, isDifferentiateWithoutColorOn: Bool) {
        let (pigment, partner): (ColorResource, ColorResource) =
            switch topicColor {
            case .tyrianPurple: (.tyrianPurple, .violet)
            case .cinnabar: (.cinnabar, .raspberry)
            case .egyptianBlue: (.egyptianBlue, .sky)
            case .verdigris: (.verdigris, .mustard)
            }
        self.init(isDifferentiateWithoutColorOn ? partner : pigment)
    }
}

#Preview {
    // Each pigment beside its partner, in light and dark.
    HStack(spacing: 0) {
        ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
            Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                ForEach(TopicColor.allCases, id: \.self) { topicColor in
                    GridRow {
                        Rectangle()
                            .fill(Color(topicColor, isDifferentiateWithoutColorOn: false))
                        Rectangle()
                            .fill(Color(topicColor, isDifferentiateWithoutColorOn: true))
                    }
                    .frame(width: 64, height: 44)
                }
            }
            .padding()
            .background(.background)
            .environment(\.colorScheme, scheme)
        }
    }
}
