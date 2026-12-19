//
//  AppPage.swift
//  MyRomanEmpire
//

/// The app's pages, in the order they sit side by side, left to right.
///
/// Nonisolated, since a scroll position, which can be used off the main
/// actor, identifies pages by it.
nonisolated enum AppPage: CaseIterable, Hashable, Identifiable {
    /// How often and where topics come to mind, over time.
    case trends
    /// The topic tiles, where a tap logs a thought.
    case home
    /// The app's settings, such as its font, and About.
    case settings

    var id: Self { self }
}
