//
//  SettingsPage.swift
//  MyRomanEmpire
//

import SwiftUI

/// The Settings page: a menu of screens, Font and About for now. A screen
/// opens over the menu, with a back button, and the page bar stays below.
struct SettingsPage: View {
    /// Whether a screen from the menu is open. While it is, swiping between
    /// pages is locked, so a swipe back to the menu can't slide to the home
    /// page instead.
    @Binding var isScreenOpen: Bool
    /// How far the page bar reaches up from the bottom of the screen, or 0
    /// when it runs down a side.
    let bottomBarDepth: CGFloat

    @AppStorage(TitleFont.storageKey) private var titleFont = TitleFont.cinzel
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
                case .font:
                    FontSettingsPage()
                case .about:
                    AboutPage()
                }
            }
        }
        // Room to scroll the last row clear of the page bar. The stack lays
        // its screens out over the whole screen, so they're given only the
        // screen's own safe area, not the bar's.
        .contentMargins(.bottom, bottomBarDepth, for: .scrollContent)
        .onChange(of: path.isEmpty, initial: true) { _, isEmpty in
            isScreenOpen = !isEmpty
        }
    }

    private var menu: some View {
        List {
            NavigationLink(value: SettingsScreen.font) {
                LabeledContent {
                    Text(titleFont.name)
                } label: {
                    Label("Font", systemImage: "textformat")
                }
            }
            NavigationLink(value: SettingsScreen.about) {
                Label("About", systemImage: "info.circle")
            }
        }
        .listStyle(.plain)
    }
}

/// The screens the Settings menu opens.
private enum SettingsScreen: Hashable {
    case font
    case about
}

#Preview {
    SettingsPage(isScreenOpen: .constant(false), bottomBarDepth: 0)
}
