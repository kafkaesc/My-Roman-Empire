//
//  Appearance.swift
//  MyRomanEmpire
//

import UIKit

/// Whether the app is light, dark or matches the system, chosen in Settings.
enum Appearance: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    /// The `UserDefaults` key the choice is saved under.
    static let storageKey = "appearance"
    static let standard = Appearance.system

    var id: Self { self }

    var name: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    /// The window style that shows it. Unspecified matches the system.
    var interfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: .unspecified
        case .light: .light
        case .dark: .dark
        }
    }
}
