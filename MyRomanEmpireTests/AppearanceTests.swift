//
//  AppearanceTests.swift
//  MyRomanEmpireTests
//

import Testing
import UIKit

@testable import MyRomanEmpire

/// `Appearance` is main-actor isolated, like the rest of the app.
@MainActor
struct AppearanceTests {
    @Test("The app matches the system until another appearance is chosen")
    func standardIsSystem() {
        #expect(Appearance.standard == .system)
    }

    @Test("The choice is saved under a key that must not change")
    func storageKey() {
        #expect(Appearance.storageKey == "appearance")
    }

    @Test(
        "Each choice is saved under a raw value that must not change",
        arguments: [
            (Appearance.system, "system"),
            (.light, "light"),
            (.dark, "dark"),
        ]
    )
    func rawValues(appearance: Appearance, rawValue: String) {
        #expect(appearance.rawValue == rawValue)
        #expect(Appearance(rawValue: rawValue) == appearance)
    }

    @Test(
        "Each choice sets the window style that shows it",
        arguments: [
            (Appearance.system, UIUserInterfaceStyle.unspecified),
            (.light, .light),
            (.dark, .dark),
        ]
    )
    func interfaceStyles(appearance: Appearance, style: UIUserInterfaceStyle) {
        #expect(appearance.interfaceStyle == style)
    }
}
