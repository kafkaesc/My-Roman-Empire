//
//  TitleFontTests.swift
//  MyRomanEmpireTests
//

import Testing
import UIKit
@testable import MyRomanEmpire

/// `TitleFont` is main-actor isolated, like the rest of the app.
@MainActor
struct TitleFontTests {
    @Test("Every title font is bundled and registers under its PostScript name")
    func everyFontIsAvailable() {
        for titleFont in TitleFont.allCases {
            // Asking for the font registers the bundled fonts.
            _ = titleFont.font

            #expect(UIFont(name: titleFont.postScriptName, size: 34) != nil, "\(titleFont.name) isn't available")
        }
    }

    @Test("Saved choices keep their names, so a stored setting still loads")
    func storedNamesAreStable() {
        #expect(TitleFont.allCases.map(\.rawValue) == ["cinzel", "forum", "lexend"])
    }
}
