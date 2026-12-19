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
    /// About the app, permissions and the like.
    case settings

    var id: Self { self }
}
