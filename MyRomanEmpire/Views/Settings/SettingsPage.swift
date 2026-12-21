//
//  SettingsPage.swift
//  MyRomanEmpire
//

import SwiftUI

/// The Settings page: a menu of the About and Font screens, with the
/// appearance chosen right in the menu. A screen opens over the menu, with a
/// back button, and the page bar stays below.
struct SettingsPage: View {
    /// Whether a screen from the menu is open, which locks swiping between
    /// pages, so a swipe back to the menu can't slide to the home page.
    @Binding var isScreenOpen: Bool
    /// How far the page bar reaches up from the bottom of the safe area, or 0
    /// when it runs down a side.
    let bottomBarDepth: CGFloat

    @Environment(\.titleFont) private var titleFont
    @AppStorage(Appearance.storageKey) private var appearance = Appearance.standard
    /// Whether a new appearance is still spreading,
    /// which holds off another choice.
    @State private var isRevealingAppearance = false
    @State private var path: [SettingsScreen] = []

    var body: some View {
        NavigationStack(path: $path) {
            VStack(spacing: 0) {
                PageTitle("Settings")
                menu
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: SettingsScreen.self) { screen in
                switch screen {
                case .about:
                    AboutPage()
                case .font:
                    FontSettingsPage()
                }
            }
        }
        // Room to scroll the last row clear of the page bar, since the
        // stack's screens get the screen's safe area but not the bar's.
        .contentMargins(.bottom, bottomBarDepth, for: .scrollContent)
        .onChange(of: path.isEmpty, initial: true) { _, isEmpty in
            isScreenOpen = !isEmpty
        }
    }

    private var menu: some View {
        // In alphabetical order.
        List {
            NavigationLink(value: SettingsScreen.about) {
                Label("About", systemImage: "info.circle")
            }
            appearancePicker
            NavigationLink(value: SettingsScreen.font) {
                LabeledContent {
                    Text(titleFont.name)
                } label: {
                    Label("Font", systemImage: "textformat")
                }
            }
        }
        .listStyle(.plain)
    }

    /// The appearance choice. A new look spreads out from the half-filled
    /// circle, and no other choice is taken until it covers the screen.
    /// The segments stay in the system font even with Lexend, since SwiftUI
    /// doesn't pass a font to them.
    private var appearancePicker: some View {
        Label {
            HStack {
                Text("Appearance")
                Spacer(minLength: 8)
                Picker("Appearance", selection: $appearance) {
                    ForEach(Appearance.allCases) { option in
                        Text(option.name)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                // Not `disabled`, which would dim the segments mid-reveal.
                .allowsHitTesting(!isRevealingAppearance)
            }
        } icon: {
            Image(systemName: "circle.lefthalf.filled")
                .revealsAppearance(appearance, isRevealing: $isRevealingAppearance)
        }
    }
}

/// The screens the Settings menu opens.
private enum SettingsScreen: Hashable {
    case about
    case font
}

#Preview {
    SettingsPage(isScreenOpen: .constant(false), bottomBarDepth: 0)
}
