//
//  PageBar.swift
//  MyRomanEmpire
//

import SwiftUI

/// The dark bar for moving between pages: Trends, then the MRE logo in a
/// gold-ringed circle for the home page, then Settings. The circle rises out
/// of the bar toward the page.
///
/// It runs along the bottom of the screen, or in landscape on iPhone, down
/// one side, with Trends at the top.
///
/// The selected page's icon is gold, and the others are a faded white.
struct PageBar: View {
    @Binding var selection: AppPage
    /// The screen edge the bar runs along: bottom, leading or trailing.
    let edge: Edge
    /// Whether a tap moves to another page. Off while the home page has a
    /// card open or is in edit mode.
    let isEnabled: Bool

    /// How far the bar reaches in from its edge, emblem included.
    static let depth = thickness + emblemRise

    private static let thickness: CGFloat = 56
    private static let emblemSize: CGFloat = 76
    /// How far the emblem rises out of the bar toward the page.
    private static let emblemRise: CGFloat = 28
    private static let ringWidth: CGFloat = 3
    /// Unselected icons. White at 40% over the bar's dark brown is 3.8:1,
    /// past the 3:1 WCAG asks of icons that identify controls, while staying
    /// well short of the selected gold's 6.8:1, so the two read apart.
    private static let unselectedColor = Color.white.opacity(0.4)

    private var isVertical: Bool { edge != .bottom }

    /// The side facing the page, which the emblem rises toward.
    private var innerEdge: Edge {
        switch edge {
        case .top: .bottom
        case .bottom: .top
        case .leading: .trailing
        case .trailing: .leading
        }
    }

    private var innerAlignment: Alignment {
        switch innerEdge {
        case .top: .top
        case .bottom: .bottom
        case .leading: .leading
        case .trailing: .trailing
        }
    }

    private var stack: AnyLayout {
        if isVertical { return AnyLayout(VStackLayout(spacing: 0)) }
        return AnyLayout(HStackLayout(spacing: 0))
    }

    var body: some View {
        stack {
            sideButton(.trends, title: "Trends", systemImage: "chart.line.uptrend.xyaxis")
            // The emblem's spot, so the side buttons center in what's left.
            Color.clear
                .frame(width: Self.emblemSize, height: Self.emblemSize)
            sideButton(.settings, title: "Settings", systemImage: "gearshape")
        }
        .frame(
            width: isVertical ? Self.thickness : nil,
            height: isVertical ? nil : Self.thickness
        )
        .background {
            Rectangle()
                .fill(.brandDark)
                .ignoresSafeArea(edges: Edge.Set(edge))
        }
        // Room for the emblem to rise out of the bar, so nothing on the page
        // sits under it. After the background, so the bar doesn't fill it,
        // and before the emblem, which lines up with its far side.
        .padding(Edge.Set(innerEdge), Self.emblemRise)
        .overlay(alignment: innerAlignment) {
            emblem
        }
        // Not `disabled`, which would fade the whole bar, letting the page
        // show through the emblem. The bar looks the same while locked.
        .allowsHitTesting(isEnabled)
    }

    private func sideButton(_ page: AppPage, title: String, systemImage: String) -> some View {
        Button {
            select(page)
        } label: {
            Image(systemName: systemImage)
                .font(.system(size: 24))
                .foregroundStyle(iconColor(for: page))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selection == page ? .isSelected : [])
    }

    /// The MRE logo in a dark circle with a gold ring. The ring stays gold
    /// on every page, and the logo fades to white off the home page.
    private var emblem: some View {
        Button {
            select(.home)
        } label: {
            // A template, so it takes the icon color. It's all one gold.
            Image(.mreLogo)
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .foregroundStyle(iconColor(for: .home))
                .padding(7)
                .frame(width: Self.emblemSize, height: Self.emblemSize)
                .background(.brandDark, in: .circle)
                .overlay {
                    Circle()
                        .strokeBorder(.brandGold, lineWidth: Self.ringWidth)
                }
                .contentShape(.circle)
        }
        .buttonStyle(EmblemButtonStyle())
        .accessibilityLabel("My Roman Empire")
        .accessibilityAddTraits(selection == .home ? .isSelected : [])
    }

    private func iconColor(for page: AppPage) -> Color {
        if selection == page { return .brandGold }
        return Self.unselectedColor
    }

    /// Also checks `isEnabled` itself, since VoiceOver can activate a
    /// button that ignores touches.
    private func select(_ page: AppPage) {
        guard isEnabled else { return }
        withAnimation(Motion.reflow) {
            selection = page
        }
    }
}

/// Presses the emblem in slightly, like a tile, instead of fading it like
/// the plain style, which would let the page show through the part of it
/// above the bar.
private struct EmblemButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(Motion.press, value: configuration.isPressed)
    }
}

#Preview {
    @Previewable @State var selection = AppPage.home
    VStack {
        Spacer()
        PageBar(selection: $selection, edge: .bottom, isEnabled: true)
    }
}
